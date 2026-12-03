# Project-level configuration.
cmake_minimum_required(VERSION 3.14)
project(sanovabase_client LANGUAGES CXX)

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
if(NOT SANOVABASE_ZLIB_DLL_COUNT EQUAL 1)
  message(FATAL_ERROR
    "Expected exactly one release zlib DLL in ${SANOVABASE_TDLIB_DIR}; "
    "found ${SANOVABASE_ZLIB_DLL_COUNT}: ${SANOVABASE_ZLIB_DLLS}")
endif()
list(GET SANOVABASE_ZLIB_DLLS 0 SANOVABASE_ZLIB_DLL)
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
