/// Platform-specific imports for plugin registration.
///
/// This file uses conditional imports to export the correct platform
/// implementation for the dartPluginClass registration.

// DeviceFilter is pure Dart, available on all platforms
export 'device_filter.dart' show DeviceFilter;

// Web platform - uses stub on non-web platforms
export 'web/hid_web.dart' if (dart.library.io) 'web/hid_web_stub.dart' show HidWeb;

// Desktop platforms (Windows, macOS, Linux) - uses stub on web (JS and Wasm).
// `dart.library.io` is false on both dart2js and dart2wasm, so the stub is
// selected for every web target (unlike `dart.library.html`, which is only
// true for dart2js and would pull in dart:ffi on wasm).
export 'desktop/hid_desktop_stub.dart' if (dart.library.io) 'desktop/hid_desktop.dart' show HidWindows, HidMacos, HidLinux;

// Android platform - real implementation on dart:io platforms, stub on web
// (JS and Wasm).
export 'android/hid_android_stub.dart' if (dart.library.io) 'android/hid_android.dart' show HidAndroid;
