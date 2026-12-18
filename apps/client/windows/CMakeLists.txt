# Project-level configuration.
cmake_minimum_required(VERSION 3.14)
project(sanovabase_client LANGUAGES CXX)

# Ninja does not inherit the Visual Studio generator's resource-tool defaults.
# Resolve them from the active v145 developer environment before Flutter's
# plugin subprojects call `project()` and run compiler checks.
if(WIN32 AND CMAKE_GENERATOR MATCHES "Ninja")
  find_program(SANOVABASE_RC_COMPILER NAMES rc.exe)
  find_program(SANOVABASE_MT_COMPILER NAMES mt.exe)
  if(NOT SANOVABASE_RC_COMPILER OR NOT SANOVABASE_MT_COMPILER)
    message(FATAL_ERROR
      "Windows SDK resource tools rc.exe and mt.exe are required for the "
      "v145 Ninja build.")
  endif()
  set(CMAKE_RC_COMPILER "${SANOVABASE_RC_COMPILER}" CACHE FILEPATH "" FORCE)
  set(CMAKE_MT "${SANOVABASE_MT_COMPILER}" CACHE FILEPATH "" FORCE)
endif()

set(SANOVABASE_DISABLE_CALLS "$ENV{SANOVABASE_DISABLE_CALLS}")

if(MSVC AND NOT SANOVABASE_DISABLE_CALLS STREQUAL "1")
  if(CMAKE_GENERATOR MATCHES "Visual Studio" AND
     NOT CMAKE_VS_PLATFORM_TOOLSET STREQUAL "v145")
    message(FATAL_ERROR
      "Telegram Calls Windows builds require PlatformToolset v145. "
      "Detected '${CMAKE_VS_PLATFORM_TOOLSET}'. Refusing MSVC fallback.")
  elseif(NOT CMAKE_GENERATOR MATCHES "Visual Studio" AND MSVC_VERSION LESS 1952)
    message(FATAL_ERROR
      "Telegram Calls Windows builds require MSVC 19.52/v145. "
      "Detected MSVC_VERSION=${MSVC_VERSION}. Refusing MSVC fallback.")
  endif()
endif()

# Some Flutter Windows plugins publish their include paths through an MSBuild
# `.targets` file. The Ninja generator cannot evaluate that file, although the
# NuGet package is installed correctly. Propagate the WIL include root to
# plugin subdirectories explicitly; Visual Studio generators keep their normal
# target import path.
if(CMAKE_GENERATOR MATCHES "Ninja")
  include_directories(
    "${CMAKE_BINARY_DIR}/packages/Microsoft.Windows.ImplementationLibrary/include")
endif()

# The name of the executable created for the application. Change this to change
# the on-disk name of your application.
set(BINARY_NAME "sanovabase_client")

# Explicitly opt in to modern CMake behaviors to avoid warnings with recent
# versions of CMake.
cmake_policy(VERSION 3.14...3.25)

# Define build configuration option.
get_property(IS_MULTICONFIG GLOBAL PROPERTY GENERATOR_IS_MULTI_CONFIG)
if(IS_MULTICONFIG)
  set(CMAKE_CONFIGURATION_TYPES "Debug;Profile;Release"
    CACHE STRING "" FORCE)
else()
  if(NOT CMAKE_BUILD_TYPE AND NOT CMAKE_CONFIGURATION_TYPES)
    set(CMAKE_BUILD_TYPE "Debug" CACHE
      STRING "Flutter build mode" FORCE)
    set_property(CACHE CMAKE_BUILD_TYPE PROPERTY STRINGS
      "Debug" "Profile" "Release")
  endif()
endif()
# Define settings for the Profile build mode.
set(CMAKE_EXE_LINKER_FLAGS_PROFILE "${CMAKE_EXE_LINKER_FLAGS_RELEASE}")
set(CMAKE_SHARED_LINKER_FLAGS_PROFILE "${CMAKE_SHARED_LINKER_FLAGS_RELEASE}")
set(CMAKE_C_FLAGS_PROFILE "${CMAKE_C_FLAGS_RELEASE}")
set(CMAKE_CXX_FLAGS_PROFILE "${CMAKE_CXX_FLAGS_RELEASE}")

# Use Unicode for all projects.
add_definitions(-DUNICODE -D_UNICODE)

# Compilation settings that should be applied to most targets.
#
# Be cautious about adding new options here, as plugins use this function by
# default. In most cases, you should add new options to specific targets instead
# of modifying this function.
function(APPLY_STANDARD_SETTINGS TARGET)
  target_compile_features(${TARGET} PUBLIC cxx_std_17)
  target_compile_options(${TARGET} PRIVATE /W4 /WX /wd4100)
  target_compile_options(${TARGET} PRIVATE /EHsc)
  target_compile_definitions(${TARGET} PRIVATE "_HAS_EXCEPTIONS=0")
  target_compile_definitions(${TARGET} PRIVATE "$<$<CONFIG:Debug>:_DEBUG>")
endfunction()

# Flutter library and tool build rules.
set(FLUTTER_MANAGED_DIR "${CMAKE_CURRENT_SOURCE_DIR}/flutter")
add_subdirectory(${FLUTTER_MANAGED_DIR})

# TDLib is supplied as an external, officially built artifact.  The path is
# intentionally provided by the environment so local development and CI use
# the same packaging contract without embedding a machine-specific path in
# the repository.
set(SANOVABASE_TDLIB_DIR "$ENV{SANOVABASE_TDLIB_DIR}")
if(NOT SANOVABASE_TDLIB_DIR)
  message(FATAL_ERROR
    "SANOVABASE_TDLIB_DIR is required for Windows builds. "
    "Set it to the directory containing tdjson.dll and its runtime DLLs.")
endif()
if(NOT IS_ABSOLUTE "${SANOVABASE_TDLIB_DIR}")
  message(FATAL_ERROR
    "SANOVABASE_TDLIB_DIR must be an absolute path: ${SANOVABASE_TDLIB_DIR}")
endif()
file(TO_CMAKE_PATH "${SANOVABASE_TDLIB_DIR}" SANOVABASE_TDLIB_DIR)

# Telegram Calls can either be built from the pinned source by the native CMake
# target or consumed as a verified prebuilt artifact. The build mode is
# explicit; there is no PATH fallback. CI may set SANOVABASE_DISABLE_CALLS=1
# when the verified native dependency bundle is not available on the runner.
set(SANOVABASE_BUILD_CALLS_NATIVE "$ENV{SANOVABASE_BUILD_CALLS_NATIVE}")
set(SANOVABASE_CALLS_NATIVE_DIR "$ENV{SANOVABASE_CALLS_NATIVE_DIR}")
if(SANOVABASE_DISABLE_CALLS STREQUAL "1")
  message(STATUS "Telegram Calls native target disabled for this CI build")
elseif(NOT SANOVABASE_BUILD_CALLS_NATIVE AND NOT SANOVABASE_CALLS_NATIVE_DIR)
  message(FATAL_ERROR
    "SANOVABASE_CALLS_NATIVE_DIR is required for Windows builds. "
    "Set it to the directory containing tg_calls_native.dll.")
elseif(NOT SANOVABASE_BUILD_CALLS_NATIVE AND NOT IS_ABSOLUTE "${SANOVABASE_CALLS_NATIVE_DIR}")
  message(FATAL_ERROR
    "SANOVABASE_CALLS_NATIVE_DIR must be an absolute path: "
    "${SANOVABASE_CALLS_NATIVE_DIR}")
elseif(NOT SANOVABASE_BUILD_CALLS_NATIVE)
  file(TO_CMAKE_PATH "${SANOVABASE_CALLS_NATIVE_DIR}" SANOVABASE_CALLS_NATIVE_DIR)
  set(SANOVABASE_CALLS_NATIVE_DLL
    "${SANOVABASE_CALLS_NATIVE_DIR}/tg_calls_native.dll")
  if(NOT EXISTS "${SANOVABASE_CALLS_NATIVE_DLL}")
    message(FATAL_ERROR
      "Telegram Calls native artifact not found: ${SANOVABASE_CALLS_NATIVE_DLL}")
  endif()
else()
  foreach(required_calls_input
      SANOVABASE_CALLS_SOURCE_DIR
      SANOVABASE_WEBRTC_ROOT
      SANOVABASE_RNNOISE_ROOT
      SANOVABASE_ZLIB_ROOT
      SANOVABASE_RNNOISE_LIB
      SANOVABASE_ZLIB_LIB)
    if(NOT DEFINED ENV{${required_calls_input}} OR
       "$ENV{${required_calls_input}}" STREQUAL "")
      message(FATAL_ERROR
        "${required_calls_input} is required when SANOVABASE_BUILD_CALLS_NATIVE=1")
    endif()
    set(${required_calls_input} "$ENV{${required_calls_input}}")
    if(NOT IS_ABSOLUTE "${${required_calls_input}}")
      message(FATAL_ERROR "${required_calls_input} must be an absolute path")
    endif()
  endforeach()
  file(TO_CMAKE_PATH "${SANOVABASE_CALLS_SOURCE_DIR}" SANOVABASE_CALLS_SOURCE_DIR)
  file(TO_CMAKE_PATH "${SANOVABASE_WEBRTC_ROOT}" SANOVABASE_WEBRTC_ROOT)
  file(TO_CMAKE_PATH "${SANOVABASE_RNNOISE_LIB}" SANOVABASE_RNNOISE_LIB)
  file(TO_CMAKE_PATH "${SANOVABASE_ZLIB_LIB}" SANOVABASE_ZLIB_LIB)
  add_subdirectory("${CMAKE_CURRENT_SOURCE_DIR}/native"
    "${CMAKE_BINARY_DIR}/sanovabase_calls_native")
  set(SANOVABASE_CALLS_NATIVE_DLL
    "$<TARGET_FILE:sanovabase_telegram_calls>")
endif()

set(SANOVABASE_CALLS_RUNTIME_DIR "$ENV{SANOVABASE_CALLS_RUNTIME_DIR}")
if(SANOVABASE_DISABLE_CALLS STREQUAL "1")
  set(SANOVABASE_CALLS_RUNTIME_DIR "")
elseif(NOT SANOVABASE_CALLS_RUNTIME_DIR OR
   NOT IS_ABSOLUTE "${SANOVABASE_CALLS_RUNTIME_DIR}")
  message(FATAL_ERROR
    "SANOVABASE_CALLS_RUNTIME_DIR must be an absolute directory containing "
    "the v145 /MD runtime DLLs.")
endif()
file(TO_CMAKE_PATH "${SANOVABASE_CALLS_RUNTIME_DIR}" SANOVABASE_CALLS_RUNTIME_DIR)
if(NOT SANOVABASE_DISABLE_CALLS STREQUAL "1")
  foreach(SANOVABASE_CALLS_RUNTIME_NAME
      msvcp140.dll vcruntime140.dll vcruntime140_1.dll)
    if(NOT EXISTS "${SANOVABASE_CALLS_RUNTIME_DIR}/${SANOVABASE_CALLS_RUNTIME_NAME}")
      message(FATAL_ERROR
        "Required Calls runtime dependency not found: "
        "${SANOVABASE_CALLS_RUNTIME_DIR}/${SANOVABASE_CALLS_RUNTIME_NAME}")
    endif()
  endforeach()
endif()

set(SANOVABASE_WINDOWS_DLL_MANIFEST "$ENV{SANOVABASE_WINDOWS_DLL_MANIFEST}")
if(NOT SANOVABASE_WINDOWS_DLL_MANIFEST OR
   NOT IS_ABSOLUTE "${SANOVABASE_WINDOWS_DLL_MANIFEST}" OR
   NOT EXISTS "${SANOVABASE_WINDOWS_DLL_MANIFEST}")
  message(FATAL_ERROR
    "SANOVABASE_WINDOWS_DLL_MANIFEST must point to the trusted hash manifest "
    "used to verify packaged native DLLs.")
endif()
file(TO_CMAKE_PATH "${SANOVABASE_WINDOWS_DLL_MANIFEST}"
  SANOVABASE_WINDOWS_DLL_MANIFEST)
if(SANOVABASE_DISABLE_CALLS STREQUAL "1")
  # No native Calls target is created in this explicit CI-only mode.
elseif(NOT SANOVABASE_BUILD_CALLS_NATIVE)
  add_library(sanovabase_telegram_calls SHARED IMPORTED GLOBAL)
  set_target_properties(sanovabase_telegram_calls PROPERTIES
    IMPORTED_LOCATION "${SANOVABASE_CALLS_NATIVE_DLL}")
endif()

set(SANOVABASE_TDLIB_DLL "${SANOVABASE_TDLIB_DIR}/tdjson.dll")
if(NOT EXISTS "${SANOVABASE_TDLIB_DLL}")
  message(FATAL_ERROR
    "TDLib artifact not found: ${SANOVABASE_TDLIB_DLL}")
endif()

set(SANOVABASE_SSL_DLL "${SANOVABASE_TDLIB_DIR}/libssl-3-x64.dll")
set(SANOVABASE_CRYPTO_DLL "${SANOVABASE_TDLIB_DIR}/libcrypto-3-x64.dll")
if(NOT EXISTS "${SANOVABASE_SSL_DLL}")
  message(FATAL_ERROR "TDLib runtime dependency not found: ${SANOVABASE_SSL_DLL}")
endif()
if(NOT EXISTS "${SANOVABASE_CRYPTO_DLL}")
  message(FATAL_ERROR "TDLib runtime dependency not found: ${SANOVABASE_CRYPTO_DLL}")
endif()

# vcpkg's zlib DLL filename is port-version dependent (for example zlib1.dll
# or libz.dll). Resolve the release DLL from the supplied artifact directory
# instead of renaming it, because the import name is encoded in tdjson.dll.
file(GLOB SANOVABASE_ZLIB_DLLS
  "${SANOVABASE_TDLIB_DIR}/zlib*.dll"
  "${SANOVABASE_TDLIB_DIR}/libz.dll")
if(NOT SANOVABASE_ZLIB_DLLS)
  message(FATAL_ERROR
    "TDLib zlib runtime dependency not found in ${SANOVABASE_TDLIB_DIR}")
endif()
list(LENGTH SANOVABASE_ZLIB_DLLS SANOVABASE_ZLIB_DLL_COUNT)
if(SANOVABASE_ZLIB_DLL_COUNT GREATER 1)
  # A Flutter build directory can contain a stale zlib1.dll from an older
  # TDLib packaging step. tdjson.dll's import name is authoritative; the
  # verified current runtime imports libz.dll.
  list(FIND SANOVABASE_ZLIB_DLLS
    "${SANOVABASE_TDLIB_DIR}/libz.dll" SANOVABASE_LIBZ_INDEX)
  if(SANOVABASE_LIBZ_INDEX LESS 0)
    message(FATAL_ERROR
      "Multiple zlib runtimes found and libz.dll is absent: "
      "${SANOVABASE_ZLIB_DLLS}")
  endif()
  set(SANOVABASE_ZLIB_DLL "${SANOVABASE_TDLIB_DIR}/libz.dll")
elseif(NOT SANOVABASE_ZLIB_DLL_COUNT EQUAL 1)
  message(FATAL_ERROR
    "Expected exactly one release zlib DLL in ${SANOVABASE_TDLIB_DIR}; "
    "found ${SANOVABASE_ZLIB_DLL_COUNT}: ${SANOVABASE_ZLIB_DLLS}")
else()
  list(GET SANOVABASE_ZLIB_DLLS 0 SANOVABASE_ZLIB_DLL)
endif()
get_filename_component(SANOVABASE_ZLIB_DLL_NAME "${SANOVABASE_ZLIB_DLL}" NAME)

find_program(SANOVABASE_POWERSHELL_EXECUTABLE
  NAMES pwsh.exe powershell.exe)
if(NOT SANOVABASE_POWERSHELL_EXECUTABLE)
  message(FATAL_ERROR
    "PowerShell is required to validate loading tdjson.dll.")
endif()
execute_process(
  COMMAND "${SANOVABASE_POWERSHELL_EXECUTABLE}"
    -NoProfile -NonInteractive -ExecutionPolicy Bypass
    -File "${CMAKE_CURRENT_SOURCE_DIR}/cmake/validate_tdjson_windows.ps1"
    -DllPath "${SANOVABASE_TDLIB_DLL}"
    -DependencyDirectory "${SANOVABASE_TDLIB_DIR}"
    -RequireX64
    -RequiredExport "td_create_client_id,td_send,td_receive,td_execute"
  RESULT_VARIABLE SANOVABASE_LOAD_RESULT
  OUTPUT_VARIABLE SANOVABASE_LOAD_OUTPUT
  ERROR_VARIABLE SANOVABASE_LOAD_ERROR
)
if(NOT SANOVABASE_LOAD_RESULT EQUAL 0)
  message(FATAL_ERROR
    "Windows native loader could not load tdjson.dll. "
    "${SANOVABASE_LOAD_ERROR}${SANOVABASE_LOAD_OUTPUT}")
endif()

# Application build; see runner/CMakeLists.txt.  This must come after the
# TDLib contract is established because the runner owns the post-build copy.
add_subdirectory("runner")


# Generated plugin build rules, which manage building the plugins and adding
# them to the application.
include(flutter/generated_plugins.cmake)

# The Windows plugin targets above are authored for MSBuild and normally get
# these paths from imported NuGet `.targets` files. When the verified v145
# toolchain is driven through Ninja, make the native include/library inputs
# explicit so the plugin sources remain buildable without changing their
# packages.
if(CMAKE_GENERATOR MATCHES "Ninja")
  file(GLOB SANOVABASE_WIL_INCLUDE_DIRS
    "${CMAKE_BINARY_DIR}/packages/Microsoft.Windows.ImplementationLibrary*/include"
    "${CMAKE_BINARY_DIR}/plugins/*/packages/Microsoft.Windows.ImplementationLibrary*/include")
  if(TARGET audioplayers_windows_plugin AND SANOVABASE_WIL_INCLUDE_DIRS)
    target_include_directories(audioplayers_windows_plugin PRIVATE
      ${SANOVABASE_WIL_INCLUDE_DIRS})
  endif()

  file(GLOB SANOVABASE_WEBVIEW_PACKAGE_DIRS
    "${CMAKE_BINARY_DIR}/plugins/webview_flutter_windows/packages/Microsoft.Web.WebView2.*/build/native")
  list(LENGTH SANOVABASE_WEBVIEW_PACKAGE_DIRS SANOVABASE_WEBVIEW_PACKAGE_COUNT)
  if(TARGET webview_flutter_windows_plugin AND
     SANOVABASE_WEBVIEW_PACKAGE_COUNT GREATER 0)
    list(GET SANOVABASE_WEBVIEW_PACKAGE_DIRS 0 SANOVABASE_WEBVIEW_NATIVE_DIR)
    target_include_directories(webview_flutter_windows_plugin PRIVATE
      "${SANOVABASE_WEBVIEW_NATIVE_DIR}/include"
      "${SANOVABASE_WEBVIEW_NATIVE_DIR}/include-winrt"
      ${SANOVABASE_WIL_INCLUDE_DIRS})
    target_link_directories(webview_flutter_windows_plugin PRIVATE
      "${SANOVABASE_WEBVIEW_NATIVE_DIR}/x64")
    target_link_libraries(webview_flutter_windows_plugin PRIVATE
      "${SANOVABASE_WEBVIEW_NATIVE_DIR}/x64/WebView2LoaderStatic.lib")
  endif()

  # MSBuild target files are metadata, not linker inputs. CMake's Ninja
  # generator otherwise forwards the plugin's `.targets` paths to link.exe.
  foreach(SANOVABASE_PLUGIN_TARGET
      audioplayers_windows_plugin webview_flutter_windows_plugin
      video_player_win_plugin)
    if(TARGET ${SANOVABASE_PLUGIN_TARGET})
      get_target_property(SANOVABASE_PLUGIN_LINKS
        ${SANOVABASE_PLUGIN_TARGET} LINK_LIBRARIES)
      if(SANOVABASE_PLUGIN_LINKS)
        list(FILTER SANOVABASE_PLUGIN_LINKS EXCLUDE REGEX "\\.targets$")
        set_property(TARGET ${SANOVABASE_PLUGIN_TARGET}
          PROPERTY LINK_LIBRARIES "${SANOVABASE_PLUGIN_LINKS}")
      endif()
    endif()
  endforeach()
endif()


# === Installation ===
# Support files are copied into place next to the executable, so that it can
# run in place. This is done instead of making a separate bundle (as on Linux)
# so that building and running from within Visual Studio will work.
set(BUILD_BUNDLE_DIR "$<TARGET_FILE_DIR:${BINARY_NAME}>")
# Make the "install" step default, as it's required to run.
set(CMAKE_VS_INCLUDE_INSTALL_TO_DEFAULT_BUILD 1)
# Flutter's Visual Studio generator can pre-populate the cache with the
# system default (for example C:/Program Files).  The Windows bundle must be
# installed beside the executable and must not require administrator access.
set(CMAKE_INSTALL_PREFIX "${BUILD_BUNDLE_DIR}" CACHE PATH "..." FORCE)

set(INSTALL_BUNDLE_DATA_DIR "${CMAKE_INSTALL_PREFIX}/data")
set(INSTALL_BUNDLE_LIB_DIR "${CMAKE_INSTALL_PREFIX}")

install(TARGETS ${BINARY_NAME} RUNTIME DESTINATION "${CMAKE_INSTALL_PREFIX}"
  COMPONENT Runtime)

install(FILES
  "${SANOVABASE_TDLIB_DLL}"
  "${SANOVABASE_SSL_DLL}"
  "${SANOVABASE_CRYPTO_DLL}"
  "${SANOVABASE_ZLIB_DLL}"
  DESTINATION "${INSTALL_BUNDLE_LIB_DIR}"
  COMPONENT Runtime)

if(NOT SANOVABASE_DISABLE_CALLS STREQUAL "1")
  install(FILES "${SANOVABASE_CALLS_NATIVE_DLL}"
    DESTINATION "${INSTALL_BUNDLE_LIB_DIR}"
    COMPONENT Runtime)

  install(FILES
    "${SANOVABASE_CALLS_RUNTIME_DIR}/msvcp140.dll"
    "${SANOVABASE_CALLS_RUNTIME_DIR}/vcruntime140.dll"
    "${SANOVABASE_CALLS_RUNTIME_DIR}/vcruntime140_1.dll"
    DESTINATION "${INSTALL_BUNDLE_LIB_DIR}"
    COMPONENT Runtime)
endif()

install(FILES "${FLUTTER_ICU_DATA_FILE}" DESTINATION "${INSTALL_BUNDLE_DATA_DIR}"
  COMPONENT Runtime)

install(FILES "${FLUTTER_LIBRARY}" DESTINATION "${INSTALL_BUNDLE_LIB_DIR}"
  COMPONENT Runtime)

if(PLUGIN_BUNDLED_LIBRARIES)
  install(FILES "${PLUGIN_BUNDLED_LIBRARIES}"
    DESTINATION "${INSTALL_BUNDLE_LIB_DIR}"
    COMPONENT Runtime)
endif()

# Copy the native assets provided by the hook/build.dart from all packages.
set(NATIVE_ASSETS_DIR "${PROJECT_BUILD_DIR}native_assets/windows/")
install(DIRECTORY "${NATIVE_ASSETS_DIR}"
   DESTINATION "${INSTALL_BUNDLE_LIB_DIR}"
   COMPONENT Runtime)

# Fully re-copy the assets directory on each build to avoid having stale files
# from a previous install.
set(FLUTTER_ASSET_DIR_NAME "flutter_assets")
install(CODE "
  file(REMOVE_RECURSE \"${INSTALL_BUNDLE_DATA_DIR}/${FLUTTER_ASSET_DIR_NAME}\")
  " COMPONENT Runtime)
install(DIRECTORY "${PROJECT_BUILD_DIR}/${FLUTTER_ASSET_DIR_NAME}"
  DESTINATION "${INSTALL_BUNDLE_DATA_DIR}" COMPONENT Runtime)

# Install the AOT library on non-Debug builds only.
install(FILES "${AOT_LIBRARY}" DESTINATION "${INSTALL_BUNDLE_DATA_DIR}"
  CONFIGURATIONS Profile;Release
  COMPONENT Runtime)
