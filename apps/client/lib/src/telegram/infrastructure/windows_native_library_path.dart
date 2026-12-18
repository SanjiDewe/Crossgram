import 'dart:io';

/// Resolves a packaged native library beside the application executable.
///
/// This intentionally never returns a bare DLL name: Windows must not be
/// allowed to resolve the library from the current working directory or PATH.
String packagedWindowsLibraryPath(String fileName, {String? executablePath}) {
  if (!Platform.isWindows) {
    throw UnsupportedError('Packaged Windows libraries require Windows');
  }
  if (fileName.isEmpty ||
      fileName.contains('\\') ||
      fileName.contains('/') ||
      fileName == '.' ||
      fileName == '..') {
    throw ArgumentError.value(fileName, 'fileName', 'must be a DLL basename');
  }
  final resolvedExecutable = executablePath ?? Platform.resolvedExecutable;
  final executable = File(resolvedExecutable);
  if (!executable.isAbsolute) {
    throw StateError('Windows executable path must be absolute');
  }
  final library = File(
    '${executable.parent.path}${Platform.pathSeparator}$fileName',
  );
  if (!library.existsSync()) {
    throw StateError('Packaged native library is missing: ${library.path}');
  }
  return library.path;
}
