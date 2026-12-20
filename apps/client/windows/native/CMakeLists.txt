# Native Telegram Calls target for Windows x64.
#
# The parent Flutter project supplies the verified dependency roots. This file
# deliberately names the source selection used by the Unigram Windows build:
# desktop/UWP media support, tgcalls v2, group support required by v2, and the
# small bundled json/gzip helpers. Tests, CLI, macOS, Android, and v2wasm are
# excluded from the production DLL.

if(NOT WIN32 OR NOT MSVC)
  message(FATAL_ERROR "The Telegram Calls native target requires MSVC on Windows.")
endif()
cmake_policy(SET CMP0091 NEW)

foreach(required_var
    SANOVABASE_CALLS_SOURCE_DIR
    SANOVABASE_WEBRTC_ROOT
    SANOVABASE_RNNOISE_ROOT
    SANOVABASE_ZLIB_ROOT
    SANOVABASE_RNNOISE_LIB
    SANOVABASE_ZLIB_LIB)
  if(NOT DEFINED ${required_var} OR NOT ${required_var})
    message(FATAL_ERROR "${required_var} is required to build the native Calls target.")
  endif()
endforeach()

set(_calls_source_root "${SANOVABASE_CALLS_SOURCE_DIR}")
set(_webrtc_root "${SANOVABASE_WEBRTC_ROOT}")
set(_tgcalls_root "${_calls_source_root}/tgcalls")

if(NOT EXISTS "${_calls_source_root}/telegram_calls_bridge.cpp")
  message(FATAL_ERROR "telegram_calls_bridge.cpp was not found under ${_calls_source_root}")
endif()
if(NOT EXISTS "${_webrtc_root}/headers/include")
  message(FATAL_ERROR "Verified WebRTC headers were not found under ${_webrtc_root}")
endif()
if(NOT EXISTS "${_webrtc_root}/release/lib/webrtc.lib")
  message(FATAL_ERROR "Verified WebRTC release archive was not found under ${_webrtc_root}")
endif()
if(NOT EXISTS "${SANOVABASE_RNNOISE_LIB}" OR NOT EXISTS "${SANOVABASE_ZLIB_LIB}")
  message(FATAL_ERROR "rnnoise.lib and zlib.lib are required native dependencies")
endif()

file(GLOB_RECURSE _calls_tgcalls_sources CONFIGURE_DEPENDS
  "${_tgcalls_root}/*.cpp")
list(FILTER _calls_tgcalls_sources EXCLUDE REGEX "(^|/)(android|darwin|macos|tools|Tests)(/|$)")
list(FILTER _calls_tgcalls_sources EXCLUDE REGEX "(^|/)v2wasm(/|$)")
list(FILTER _calls_tgcalls_sources EXCLUDE REGEX "(^|/)platform/fake(/|$)")
list(FILTER _calls_tgcalls_sources EXCLUDE REGEX "(^|/)av1(/|$)")
list(FILTER _calls_tgcalls_sources EXCLUDE REGEX "(^|/)desktop_capturer(/|$)")
list(FILTER _calls_tgcalls_sources EXCLUDE REGEX "(^|/)v2_4_0_0(/|$)")
list(FILTER _calls_tgcalls_sources EXCLUDE REGEX "(Test|RoundTrip|PlatformFactories)\\.cpp$")
list(FILTER _calls_tgcalls_sources EXCLUDE REGEX "(^|/)FakeVideoTrackSource\\.cpp$")

set(_calls_sources
  "${_calls_source_root}/telegram_calls_bridge.cpp"
  ${_calls_tgcalls_sources})

add_library(sanovabase_telegram_calls SHARED ${_calls_sources})
set_target_properties(sanovabase_telegram_calls PROPERTIES
  OUTPUT_NAME "tg_calls_native"
  CXX_STANDARD 20
  CXX_STANDARD_REQUIRED ON
  CXX_EXTENSIONS OFF
  # The verified WebRTC archive is MD_DynamicRelease. Keep this target on the
  # dynamic release CRT even when a multi-config generator selects Debug; a
  # /MDd object cannot be linked with this archive.
  MSVC_RUNTIME_LIBRARY "MultiThreadedDLL")

target_include_directories(sanovabase_telegram_calls PRIVATE
  "${_calls_source_root}"
  "${_tgcalls_root}"
  "${_tgcalls_root}/tgcalls"
  "${_tgcalls_root}/third-party"
  "${_webrtc_root}/headers"
  "${_webrtc_root}/headers/include"
  "${_webrtc_root}/headers/include/third_party/boringssl/src/include"
  "${SANOVABASE_RNNOISE_ROOT}/include"
  "${SANOVABASE_RNNOISE_ROOT}/src"
  "${SANOVABASE_ZLIB_ROOT}")

target_compile_options(sanovabase_telegram_calls PRIVATE /W3 /EHsc /bigobj /MD)
target_compile_definitions(sanovabase_telegram_calls PRIVATE
  WEBRTC_WIN
  TGCALLS_UWP_DESKTOP
  WIN32_LEAN_AND_MEAN
  NOMINMAX
  _USE_MATH_DEFINES
  M_PI=3.14159265358979323846
  NDEBUG)

target_link_libraries(sanovabase_telegram_calls PRIVATE
  "${_webrtc_root}/release/lib/webrtc.lib"
  "${SANOVABASE_RNNOISE_LIB}"
  "${SANOVABASE_ZLIB_LIB}"
  mf.lib
  mfplat.lib
  mfuuid.lib
  mfcore.lib
  d3d11.lib
  winmm.lib
  ws2_32.lib
  iphlpapi.lib
  ole32.lib
  user32.lib
  mmdevapi.lib
  oleaut32.lib)

target_compile_definitions(sanovabase_telegram_calls PRIVATE
  TG_CALLS_NATIVE_BUILD=1)
