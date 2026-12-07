#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>

#include <string>

#include "app_links/app_links_plugin_c_api.h"
#include "flutter_window.h"
#include "utils.h"

namespace {

bool RegisterSanovabaseProtocol() {
  wchar_t executable_path[MAX_PATH];
  const DWORD path_length =
      GetModuleFileNameW(nullptr, executable_path, MAX_PATH);
  if (path_length == 0 || path_length >= MAX_PATH) {
    return false;
  }

  HKEY protocol_key = nullptr;
  if (RegCreateKeyExW(HKEY_CURRENT_USER, L"Software\\Classes\\sanovabase",
                      0, nullptr, REG_OPTION_NON_VOLATILE,
                      KEY_CREATE_SUB_KEY | KEY_SET_VALUE, nullptr,
                      &protocol_key, nullptr) != ERROR_SUCCESS) {
    return false;
  }

  const wchar_t empty_value[] = L"";
  const bool protocol_value_set =
      RegSetValueExW(protocol_key, L"URL Protocol", 0, REG_SZ,
                     reinterpret_cast<const BYTE*>(empty_value),
                     sizeof(empty_value)) == ERROR_SUCCESS;

  HKEY command_key = nullptr;
  const bool command_key_created =
      RegCreateKeyExW(protocol_key, L"shell\\open\\command", 0, nullptr,
                      REG_OPTION_NON_VOLATILE, KEY_SET_VALUE, nullptr,
                      &command_key, nullptr) == ERROR_SUCCESS;
  RegCloseKey(protocol_key);
  if (!command_key_created) {
    return false;
  }

  const std::wstring command = L"\"" + std::wstring(executable_path) +
                               L"\" \"%1\"";
  const bool command_value_set =
      RegSetValueExW(command_key, nullptr, 0, REG_SZ,
                     reinterpret_cast<const BYTE*>(command.c_str()),
                     static_cast<DWORD>((command.size() + 1) * sizeof(wchar_t))) ==
      ERROR_SUCCESS;
  RegCloseKey(command_key);
  return protocol_value_set && command_value_set;
}

}  // namespace

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  // Forward OAuth callbacks to the already-running app instance.
  if (SendAppLinkToInstance()) {
    return EXIT_SUCCESS;
  }

  // Register the custom OAuth callback scheme for this Windows user.
  RegisterSanovabaseProtocol();

  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  // Initialize COM, so that it is available for use in the library and/or
  // plugins.
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  flutter::DartProject project(L"data");

  std::vector<std::string> command_line_arguments =
      GetCommandLineArguments();

  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project);
  Win32Window::Point origin(10, 10);
  Win32Window::Size size(1280, 720);
  if (!window.Create(L"sanovabase_client", origin, size)) {
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  ::CoUninitialize();
  return EXIT_SUCCESS;
}
