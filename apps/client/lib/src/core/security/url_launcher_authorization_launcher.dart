import 'package:url_launcher/url_launcher.dart';

import 'telegram_login_coordinator.dart';

/// Opens the server-provided authorization URL in the platform browser.
///
/// The URL is supplied by the backend at runtime. This adapter does not know
/// which identity or AI provider produced it.
final class UrlLauncherAuthorizationLauncher
    implements ExternalAuthorizationLauncher {
  const UrlLauncherAuthorizationLauncher();

  @override
  Future<bool> open(Uri authorizationUrl) =>
      launchUrl(authorizationUrl, mode: LaunchMode.externalApplication);
}
