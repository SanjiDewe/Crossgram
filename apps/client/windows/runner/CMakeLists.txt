cmake_minimum_required(VERSION 3.14)
project(runner LANGUAGES CXX)

# Define the application target. To change its name, change BINARY_NAME in the
# top-level CMakeLists.txt, not the value here, or `flutter run` will no longer
# work.
#
# Any new source files that you add to the application should be added here.
add_executable(${BINARY_NAME} WIN32
  "flutter_window.cpp"
  "main.cpp"
  "utils.cpp"
  "win32_window.cpp"
  "${FLUTTER_MANAGED_DIR}/generated_plugin_registrant.cc"
  "Runner.rc"
  "runner.exe.manifest"
)

# Apply the standard set of build settings. This can be removed for applications
# that need different build settings.
apply_standard_settings(${BINARY_NAME})

# Add preprocessor definitions for the build version.
target_compile_definitions(${BINARY_NAME} PRIVATE "FLUTTER_VERSION=\"${FLUTTER_VERSION}\"")
target_compile_definitions(${BINARY_NAME} PRIVATE "FLUTTER_VERSION_MAJOR=${FLUTTER_VERSION_MAJOR}")
target_compile_definitions(${BINARY_NAME} PRIVATE "FLUTTER_VERSION_MINOR=${FLUTTER_VERSION_MINOR}")
target_compile_definitions(${BINARY_NAME} PRIVATE "FLUTTER_VERSION_PATCH=${FLUTTER_VERSION_PATCH}")
target_compile_definitions(${BINARY_NAME} PRIVATE "FLUTTER_VERSION_BUILD=${FLUTTER_VERSION_BUILD}")

# Disable Windows macros that collide with C++ standard library functions.
target_compile_definitions(${BINARY_NAME} PRIVATE "NOMINMAX")

# Add dependency libraries and include directories. Add any application-specific
# dependencies here.
target_link_libraries(${BINARY_NAME} PRIVATE flutter flutter_wrapper_app)
target_link_libraries(${BINARY_NAME} PRIVATE "dwmapi.lib")
target_include_directories(${BINARY_NAME} PRIVATE "${CMAKE_SOURCE_DIR}")
if(NOT SANOVABASE_DISABLE_CALLS STREQUAL "1")
  add_dependencies(${BINARY_NAME} sanovabase_telegram_calls)
endif()

# Run the Flutter tool portions of the build. This must not be removed.
add_dependencies(${BINARY_NAME} flutter_assemble)

# Package the validated TDLib runtime beside the Flutter executable.  The
# artifact directory is supplied by SANOVABASE_TDLIB_DIR in the parent file.
set(SANOVABASE_CALLS_PACKAGE_COMMANDS)
set(SANOVABASE_NATIVE_VERIFY_COMMANDS)
if(NOT SANOVABASE_DISABLE_CALLS STREQUAL "1")
  list(APPEND SANOVABASE_CALLS_PACKAGE_COMMANDS
    COMMAND ${CMAKE_COMMAND} -E copy_if_different
      "${SANOVABASE_CALLS_NATIVE_DLL}"
      "$<TARGET_FILE_DIR:${BINARY_NAME}>/tg_calls_native.dll"
    COMMAND ${CMAKE_COMMAND} -E copy_if_different
      "${SANOVABASE_CALLS_RUNTIME_DIR}/msvcp140.dll"
      "$<TARGET_FILE_DIR:${BINARY_NAME}>/msvcp140.dll"
    COMMAND ${CMAKE_COMMAND} -E copy_if_different
      "${SANOVABASE_CALLS_RUNTIME_DIR}/vcruntime140.dll"
      "$<TARGET_FILE_DIR:${BINARY_NAME}>/vcruntime140.dll"
    COMMAND ${CMAKE_COMMAND} -E copy_if_different
      "${SANOVABASE_CALLS_RUNTIME_DIR}/vcruntime140_1.dll"
      "$<TARGET_FILE_DIR:${BINARY_NAME}>/vcruntime140_1.dll")
  list(APPEND SANOVABASE_NATIVE_VERIFY_COMMANDS
    COMMAND ${SANOVABASE_POWERSHELL_EXECUTABLE}
      -NoProfile -NonInteractive -ExecutionPolicy Bypass
      -File "${CMAKE_SOURCE_DIR}/cmake/verify_windows_native_bundle.ps1"
      -BundleDirectory "$<TARGET_FILE_DIR:${BINARY_NAME}>"
      -ManifestPath "${SANOVABASE_WINDOWS_DLL_MANIFEST}"
      -RequireCalls)
else()
  list(APPEND SANOVABASE_NATIVE_VERIFY_COMMANDS
    COMMAND ${SANOVABASE_POWERSHELL_EXECUTABLE}
      -NoProfile -NonInteractive -ExecutionPolicy Bypass
      -File "${CMAKE_SOURCE_DIR}/cmake/verify_windows_native_bundle.ps1"
      -BundleDirectory "$<TARGET_FILE_DIR:${BINARY_NAME}>"
      -ManifestPath "${SANOVABASE_WINDOWS_DLL_MANIFEST}")
endif()

add_custom_command(TARGET ${BINARY_NAME} POST_BUILD
  COMMAND ${CMAKE_COMMAND} -E copy_if_different
    "${SANOVABASE_TDLIB_DLL}" "$<TARGET_FILE_DIR:${BINARY_NAME}>/tdjson.dll"
  COMMAND ${CMAKE_COMMAND} -E copy_if_different
    "${SANOVABASE_SSL_DLL}"
    "$<TARGET_FILE_DIR:${BINARY_NAME}>/libssl-3-x64.dll"
  COMMAND ${CMAKE_COMMAND} -E copy_if_different
    "${SANOVABASE_CRYPTO_DLL}"
    "$<TARGET_FILE_DIR:${BINARY_NAME}>/libcrypto-3-x64.dll"
  COMMAND ${CMAKE_COMMAND} -E copy_if_different
    "${SANOVABASE_ZLIB_DLL}"
    "$<TARGET_FILE_DIR:${BINARY_NAME}>/${SANOVABASE_ZLIB_DLL_NAME}"
  ${SANOVABASE_CALLS_PACKAGE_COMMANDS}
  ${SANOVABASE_NATIVE_VERIFY_COMMANDS}
  COMMAND ${CMAKE_COMMAND} -E copy_if_different
    "$<TARGET_FILE:flutter_local_notifications_windows>"
    "$<TARGET_FILE_DIR:${BINARY_NAME}>/flutter_local_notifications_windows.dll"
  COMMENT "Packaging validated TDLib Windows runtime"
  VERBATIM
)
