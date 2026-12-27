import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// The version this phone has installed, as the store shows it ("1.0.4").
/// It was typed in by hand and stayed "1.0.0" through every release, so the
/// update message would have come back even on the newest version.
/// Null when the phone cannot tell; the server then asks for no update.
Future<String?> installedAppVersion() async {
  try {
    return (await PackageInfo.fromPlatform()).version;
  } catch (error) {
    debugPrint('[App version] $error');
    return null;
  }
}

/// Where Update goes. Admin → Settings → Mobile apps may leave the store link
/// empty (live does), and Update then did nothing; on Android it falls back
/// to the app's Play Store page.
String? appStoreUrl(String? fromServer) {
  final url = Uri.tryParse(fromServer?.trim() ?? '');
  if (url != null && url.hasScheme) return url.toString();
  return defaultTargetPlatform == TargetPlatform.android
      ? 'https://play.google.com/store/apps/details?id=com.superkarigar.employerapp'
      : null;
}
