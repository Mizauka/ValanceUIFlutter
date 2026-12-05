import 'dart:io' show Platform;

/// Detects the iOS major version on `dart:io` hosts via
/// [Platform.operatingSystemVersion] (e.g. `"Version 18.2 (Build 22C150)"` ->
/// `18`, `"Version 26.0 (Build ...)"` -> `26`). Returns `null` on non-iOS
/// platforms.
int? detectIosMajorVersion(int? Function(String osVersion) parse) {
  if (!Platform.isIOS) return null;
  return parse(Platform.operatingSystemVersion);
}
