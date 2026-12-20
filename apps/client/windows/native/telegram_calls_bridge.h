#pragma once

#include <stdint.h>

#if defined(_WIN32)
#define TG_CALLS_EXPORT __declspec(dllexport)
#else
#define TG_CALLS_EXPORT
#endif

// Signaling is a small control-plane message, not an arbitrary media buffer.
// Keep this limit at the ABI boundary so direct callers cannot force an
// unbounded native allocation before tgcalls sees the data.
#define TG_CALLS_MAX_SIGNALING_BYTES 65536u

#ifdef __cplusplus
extern "C" {
#endif

typedef void *tg_calls_handle;

typedef enum tg_calls_state {
  TG_CALLS_STATE_WAIT_INIT = 0,
  TG_CALLS_STATE_WAIT_INIT_ACK = 1,
  TG_CALLS_STATE_ESTABLISHED = 2,
  TG_CALLS_STATE_FAILED = 3,
  TG_CALLS_STATE_RECONNECTING = 4,
} tg_calls_state;

typedef enum tg_calls_audio_state {
  TG_CALLS_AUDIO_MUTED = 0,
  TG_CALLS_AUDIO_ACTIVE = 1,
} tg_calls_audio_state;

typedef enum tg_calls_video_state {
  TG_CALLS_VIDEO_INACTIVE = 0,
  TG_CALLS_VIDEO_PAUSED = 1,
  TG_CALLS_VIDEO_ACTIVE = 2,
} tg_calls_video_state;

typedef enum tg_calls_server_kind {
  TG_CALLS_SERVER_TELEGRAM_REFLECTOR = 0,
  TG_CALLS_SERVER_WEBRTC = 1,
} tg_calls_server_kind;

typedef struct tg_calls_server {
  int64_t id;
  const char *ip_address;
  const char *ipv6_address;
  uint16_t port;
  tg_calls_server_kind kind;
  const uint8_t *peer_tag;
  uint32_t peer_tag_size;
  int is_tcp;
  const char *username;
  const char *password;
  int supports_turn;
  int supports_stun;
} tg_calls_server;

typedef struct tg_calls_protocol {
  int udp_p2p;
  int udp_reflector;
  int32_t min_layer;
  int32_t max_layer;
  const char *const *library_versions;
  uint32_t library_version_count;
} tg_calls_protocol;

typedef struct tg_calls_descriptor {
  const char *version;
  const tg_calls_protocol *protocol;
  const tg_calls_server *servers;
  uint32_t server_count;
  const uint8_t *encryption_key;
  uint32_t encryption_key_size;
  int is_outgoing;
  int enable_p2p;
  double initialization_timeout_seconds;
  double receive_timeout_seconds;
  const char *custom_parameters;
  const char *audio_input_device_id;
  const char *audio_output_device_id;
} tg_calls_descriptor;

typedef struct tg_calls_callbacks {
  void (*state_updated)(void *user_data, tg_calls_state state);
  void (*signal_bars_updated)(void *user_data, int32_t bars);
  void (*audio_level_updated)(void *user_data, float level);
  void (*remote_media_state_updated)(void *user_data,
                                     tg_calls_audio_state audio,
                                     tg_calls_video_state video);
  void (*remote_battery_level_updated)(void *user_data, int is_low);
  void (*remote_preferred_aspect_ratio_updated)(void *user_data,
                                                float aspect_ratio);
  void (*signaling_data_emitted)(void *user_data, const uint8_t *data,
                                 uint32_t size);
  void (*error)(void *user_data, const char *message);
  void *user_data;
} tg_calls_callbacks;

TG_CALLS_EXPORT int tg_calls_engine_init(void);
TG_CALLS_EXPORT void tg_calls_engine_shutdown(void);

TG_CALLS_EXPORT tg_calls_handle tg_calls_create(
    const tg_calls_descriptor *descriptor,
    const tg_calls_callbacks *callbacks);
TG_CALLS_EXPORT int tg_calls_receive_signaling_data(tg_calls_handle handle,
                                                    const uint8_t *data,
                                                    uint32_t size);
TG_CALLS_EXPORT int tg_calls_set_muted(tg_calls_handle handle, int muted);
TG_CALLS_EXPORT int tg_calls_set_audio_input_device(tg_calls_handle handle,
                                                    const char *device_id);
TG_CALLS_EXPORT int tg_calls_set_audio_output_device(tg_calls_handle handle,
                                                     const char *device_id);
TG_CALLS_EXPORT int tg_calls_set_output_ducking(tg_calls_handle handle,
                                                int enabled);
TG_CALLS_EXPORT int tg_calls_set_output_gain_control(tg_calls_handle handle,
                                                     int enabled);
TG_CALLS_EXPORT int tg_calls_destroy(tg_calls_handle handle);

#ifdef __cplusplus
}
#endif
