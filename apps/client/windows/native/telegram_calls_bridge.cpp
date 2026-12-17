#include "telegram_calls_bridge.h"

#include <algorithm>
#include <atomic>
#include <array>
#include <condition_variable>
#include <cstring>
#include <memory>
#include <mutex>
#include <string>
#include <utility>
#include <vector>

#include "api/audio/create_audio_device_module.h"
#include "api/environment/environment_factory.h"
#include "tgcalls/Instance.h"
#include "tgcalls/VideoCaptureInterface.h"
#include "tgcalls/v2/InstanceV2CompatImpl.h"
#include "tgcalls/v2/InstanceV2Impl.h"
#include "tgcalls/v2/InstanceV2ReferenceImpl.h"

namespace {

struct BridgeInstance {
  std::unique_ptr<tgcalls::Instance> instance;
  tg_calls_callbacks callbacks{};
  std::mutex callback_mutex;
  std::mutex instance_mutex;
  std::atomic_bool stopping{false};
};

std::string SafeString(const char *value) {
  return value == nullptr ? std::string() : std::string(value);
}

void EmitError(BridgeInstance *bridge, const char *message) {
  if (bridge == nullptr || bridge->callbacks.error == nullptr) {
    return;
  }
  bridge->callbacks.error(bridge->callbacks.user_data, message);
}

void RegisterEngines() {
  static const auto register_v2 = tgcalls::Register<tgcalls::InstanceV2Impl>();
  static const auto register_reference =
      tgcalls::Register<tgcalls::InstanceV2ReferenceImpl>();
  static const auto register_compat =
      tgcalls::Register<tgcalls::InstanceV2CompatImpl>();
  (void)register_v2;
  (void)register_reference;
  (void)register_compat;
}

}  // namespace

extern "C" TG_CALLS_EXPORT int tg_calls_engine_init(void) {
  RegisterEngines();
  return tgcalls::Meta::Versions().empty() ? -1 : 0;
}

extern "C" TG_CALLS_EXPORT void tg_calls_engine_shutdown(void) {}

extern "C" TG_CALLS_EXPORT tg_calls_handle tg_calls_create(
    const tg_calls_descriptor *descriptor,
    const tg_calls_callbacks *callbacks) {
  if (descriptor == nullptr || descriptor->protocol == nullptr ||
      (descriptor->server_count != 0 && descriptor->servers == nullptr) ||
      descriptor->encryption_key == nullptr ||
      descriptor->encryption_key_size != tgcalls::EncryptionKey::kSize) {
    return nullptr;
  }

  auto bridge = std::make_unique<BridgeInstance>();
  if (callbacks != nullptr) {
    bridge->callbacks = *callbacks;
  }

  auto key = std::make_shared<std::array<uint8_t, tgcalls::EncryptionKey::kSize>>();
  std::copy_n(descriptor->encryption_key, key->size(), key->begin());

  tgcalls::Config config;
  config.initializationTimeout = descriptor->initialization_timeout_seconds;
  config.receiveTimeout = descriptor->receive_timeout_seconds;
  config.enableP2P = descriptor->enable_p2p != 0;
  config.allowTCP = false;
  config.enableAEC = true;
  config.enableNS = true;
  config.enableAGC = true;
  config.maxApiLayer = descriptor->protocol->max_layer;
  config.customParameters = SafeString(descriptor->custom_parameters);

  tgcalls::MediaDevicesConfig media_devices;
  media_devices.audioInputId = SafeString(descriptor->audio_input_device_id);
  media_devices.audioOutputId = SafeString(descriptor->audio_output_device_id);

  // tgcalls::Descriptor is an aggregate whose EncryptionKey intentionally has
  // no default constructor. Keep this aggregate initialization aligned with
  // the pinned Instance.h instead of inventing a wrapper-side default state.
  tgcalls::Descriptor native_descriptor{
      SafeString(descriptor->version),
      std::move(config),
      {},
      {},
      nullptr,
      {},
      tgcalls::NetworkType::Unknown,
      tgcalls::EncryptionKey(key, descriptor->is_outgoing != 0),
      std::move(media_devices),
      nullptr,
      {},
      {},
      {},
      {},
      {},
      {},
      {},
      {},
      {},
      {},
      {},
      nullptr,
      nullptr};
  native_descriptor.rtcServers.reserve(descriptor->server_count);
  native_descriptor.endpoints.reserve(descriptor->server_count);

  for (uint32_t i = 0; i < descriptor->server_count; ++i) {
    const tg_calls_server &server = descriptor->servers[i];
    if (server.kind == TG_CALLS_SERVER_TELEGRAM_REFLECTOR) {
      if (server.peer_tag_size != 0 &&
          (server.peer_tag == nullptr || server.peer_tag_size != 16)) {
        EmitError(bridge.get(), "Telegram reflector peer_tag must be 16 bytes");
        return nullptr;
      }
      tgcalls::Endpoint endpoint;
      endpoint.endpointId = server.id;
      endpoint.host.ipv4 = SafeString(server.ip_address);
      endpoint.host.ipv6 = SafeString(server.ipv6_address);
      endpoint.port = server.port;
      endpoint.type = server.is_tcp != 0 ? tgcalls::EndpointType::TcpRelay
                                         : tgcalls::EndpointType::UdpRelay;
      if (server.peer_tag_size == 16) {
        std::memcpy(endpoint.peerTag, server.peer_tag, 16);
      }
      native_descriptor.endpoints.push_back(std::move(endpoint));
    } else if (server.kind == TG_CALLS_SERVER_WEBRTC) {
      tgcalls::RtcServer rtc_server;
      rtc_server.id = static_cast<uint8_t>(server.id);
      rtc_server.host = SafeString(server.ip_address);
      if (rtc_server.host.empty()) {
        rtc_server.host = SafeString(server.ipv6_address);
      }
      rtc_server.port = server.port;
      rtc_server.login = SafeString(server.username);
      rtc_server.password = SafeString(server.password);
      rtc_server.isTurn = server.supports_turn != 0;
      rtc_server.isTcp = server.is_tcp != 0;
      native_descriptor.rtcServers.push_back(std::move(rtc_server));
    }
  }

  BridgeInstance *bridge_ptr = bridge.get();
  native_descriptor.stateUpdated = [bridge_ptr](tgcalls::State state) {
    if (bridge_ptr->callbacks.state_updated != nullptr) {
      bridge_ptr->callbacks.state_updated(
          bridge_ptr->callbacks.user_data,
          static_cast<tg_calls_state>(state));
    }
  };
  native_descriptor.audioLevelUpdated = [bridge_ptr](float level) {
    if (bridge_ptr->callbacks.audio_level_updated != nullptr) {
      bridge_ptr->callbacks.audio_level_updated(bridge_ptr->callbacks.user_data,
                                                level);
    }
  };
  native_descriptor.signalBarsUpdated = [bridge_ptr](int bars) {
    if (bridge_ptr->callbacks.signal_bars_updated != nullptr) {
      bridge_ptr->callbacks.signal_bars_updated(bridge_ptr->callbacks.user_data,
                                                bars);
    }
  };
  native_descriptor.remoteMediaStateUpdated =
      [bridge_ptr](tgcalls::AudioState audio, tgcalls::VideoState video) {
        if (bridge_ptr->callbacks.remote_media_state_updated != nullptr) {
          bridge_ptr->callbacks.remote_media_state_updated(
              bridge_ptr->callbacks.user_data,
              static_cast<tg_calls_audio_state>(audio),
              static_cast<tg_calls_video_state>(video));
        }
      };
  native_descriptor.remoteBatteryLevelIsLowUpdated = [bridge_ptr](bool low) {
    if (bridge_ptr->callbacks.remote_battery_level_updated != nullptr) {
      bridge_ptr->callbacks.remote_battery_level_updated(
          bridge_ptr->callbacks.user_data, low ? 1 : 0);
    }
  };
  native_descriptor.remotePrefferedAspectRatioUpdated = [bridge_ptr](float ratio) {
    if (bridge_ptr->callbacks.remote_preferred_aspect_ratio_updated != nullptr) {
      bridge_ptr->callbacks.remote_preferred_aspect_ratio_updated(
          bridge_ptr->callbacks.user_data, ratio);
    }
  };
  native_descriptor.signalingDataEmitted =
      [bridge_ptr](const std::vector<uint8_t> &data) {
        if (bridge_ptr->stopping.load() ||
            data.size() > TG_CALLS_MAX_SIGNALING_BYTES) {
          EmitError(bridge_ptr, "native signaling payload exceeds limit");
          return;
        }
        if (bridge_ptr->callbacks.signaling_data_emitted != nullptr) {
          bridge_ptr->callbacks.signaling_data_emitted(
              bridge_ptr->callbacks.user_data, data.data(),
              static_cast<uint32_t>(data.size()));
        }
      };
  native_descriptor.createAudioDeviceModule =
      [](webrtc::TaskQueueFactory *task_queue_factory) {
        (void)task_queue_factory;
        return webrtc::CreateAudioDeviceModule(
            webrtc::CreateEnvironment(),
            webrtc::AudioDeviceModule::kPlatformDefaultAudio);
      };

  RegisterEngines();
  bridge->instance = tgcalls::Meta::Create(
      native_descriptor.version, std::move(native_descriptor));
  if (bridge->instance == nullptr) {
    EmitError(bridge.get(), "tgcalls version is not registered");
    return nullptr;
  }
  return bridge.release();
}

extern "C" TG_CALLS_EXPORT int tg_calls_receive_signaling_data(
    tg_calls_handle handle, const uint8_t *data, uint32_t size) {
  auto *bridge = static_cast<BridgeInstance *>(handle);
  if (bridge == nullptr || bridge->stopping.load() ||
      (data == nullptr && size != 0)) {
    return -1;
  }
  if (size > TG_CALLS_MAX_SIGNALING_BYTES) return -2;
  std::lock_guard<std::mutex> lock(bridge->instance_mutex);
  if (bridge->stopping.load() || bridge->instance == nullptr) return -1;
  std::vector<uint8_t> signaling_data;
  if (size != 0) {
    signaling_data.assign(data, data + size);
  }
  bridge->instance->receiveSignalingData(signaling_data);
  return 0;
}

extern "C" TG_CALLS_EXPORT int tg_calls_set_muted(tg_calls_handle handle,
                                                   int muted) {
  auto *bridge = static_cast<BridgeInstance *>(handle);
  if (bridge == nullptr) return -1;
  std::lock_guard<std::mutex> lock(bridge->instance_mutex);
  if (bridge->stopping.load() || bridge->instance == nullptr) return -1;
  bridge->instance->setMuteMicrophone(muted != 0);
  return 0;
}

extern "C" TG_CALLS_EXPORT int tg_calls_set_audio_input_device(
    tg_calls_handle handle, const char *device_id) {
  auto *bridge = static_cast<BridgeInstance *>(handle);
  if (bridge == nullptr) return -1;
  std::lock_guard<std::mutex> lock(bridge->instance_mutex);
  if (bridge->stopping.load() || bridge->instance == nullptr) return -1;
  bridge->instance->setAudioInputDevice(SafeString(device_id));
  return 0;
}

extern "C" TG_CALLS_EXPORT int tg_calls_set_audio_output_device(
    tg_calls_handle handle, const char *device_id) {
  auto *bridge = static_cast<BridgeInstance *>(handle);
  if (bridge == nullptr) return -1;
  std::lock_guard<std::mutex> lock(bridge->instance_mutex);
  if (bridge->stopping.load() || bridge->instance == nullptr) return -1;
  bridge->instance->setAudioOutputDevice(SafeString(device_id));
  return 0;
}

extern "C" TG_CALLS_EXPORT int tg_calls_set_output_ducking(
    tg_calls_handle handle, int enabled) {
  auto *bridge = static_cast<BridgeInstance *>(handle);
  if (bridge == nullptr) return -1;
  std::lock_guard<std::mutex> lock(bridge->instance_mutex);
  if (bridge->stopping.load() || bridge->instance == nullptr) return -1;
  bridge->instance->setAudioOutputDuckingEnabled(enabled != 0);
  return 0;
}

extern "C" TG_CALLS_EXPORT int tg_calls_set_output_gain_control(
    tg_calls_handle handle, int enabled) {
  auto *bridge = static_cast<BridgeInstance *>(handle);
  if (bridge == nullptr) return -1;
  std::lock_guard<std::mutex> lock(bridge->instance_mutex);
  if (bridge->stopping.load() || bridge->instance == nullptr) return -1;
  bridge->instance->setAudioOutputGainControlEnabled(enabled != 0);
  return 0;
}

extern "C" TG_CALLS_EXPORT int tg_calls_destroy(tg_calls_handle handle) {
  auto *bridge = static_cast<BridgeInstance *>(handle);
  if (bridge == nullptr) return -1;
  std::unique_ptr<tgcalls::Instance> instance;
  {
    std::lock_guard<std::mutex> lock(bridge->instance_mutex);
    if (bridge->stopping.exchange(true)) return -1;
    instance = std::move(bridge->instance);
  }
  if (instance != nullptr) {
    // tgcalls stop() reports completion asynchronously. Do not release the
    // Instance before that callback: the worker/network threads may still
    // reference the instance and its callbacks during teardown.
    std::mutex stop_mutex;
    std::condition_variable stop_condition;
    bool stop_complete = false;
    instance->stop([&](tgcalls::FinalState) {
      {
        std::lock_guard<std::mutex> lock(stop_mutex);
        stop_complete = true;
      }
      stop_condition.notify_one();
    });
    std::unique_lock<std::mutex> lock(stop_mutex);
    stop_condition.wait(lock, [&] { return stop_complete; });
  }
  delete bridge;
  return 0;
}
