# Changelog

All notable changes to this project will be documented in this file.

## Acknowledgements

This project is a fork/modified version of [hid4flutter](https://github.com/vinsfortunato/hid4flutter) by vinsfortunato.

---

## [0.1.9] - 2026-12-24

### Fixed

- **Web and WASM compatibility on pub.dev**: `lib/src/hid_device_events.dart` imported `dart:io` for `Platform.*` checks, which made pub.dev's static analysis report `Package not compatible with platform Web` and `not compatible with runtime wasm`. Platform detection now uses `kIsWeb` / `defaultTargetPlatform` from `package:flutter/foundation.dart`, so no `dart:io` import is reachable from the package's public library on Web.

### Changed

- Reformatted the library and test sources with `dart format` to clear the formatting issues reported by pub.dev static analysis.
- Bumped the package version to `0.1.9`; updated `README.md` and `README_cn.md` version references.

---

## [0.1.8] - 2026-12-24

### Added

- **Web platform support (WebHID, restored)**: The Web platform removed in 0.1.3 is back, rebuilt on the vendored [flutter_webhid](https://github.com/ph-design/flutter_webhid) 0.3.0 bindings. Thanks to [ph-design](https://github.com/ph-design) for the excellent WebHID API bindings.
  - `Hid.requestDevice()` and `Hid.isWebHIDSupported` (web-only) are available again, along with the `HidWeb` platform implementation and `DeviceFilter` filters.
  - Web devices support enumeration (`Hid.getDevices()` with `vendorId`/`productId`/`usagePage`/`usage` filters), open/close, input/output/feature reports (`sendReport`, `sendOutputReport`, `sendFeatureReport`, `receiveFeatureReport`, `receiveReport`, `inputStream`) and `getReportDescriptor()`; `usagePage`/`usage` come from the device's HID collections.
  - `Hid.startListening()` forwards WebHID connect/disconnect events to `HidDeviceEvents.onConnected` / `onDisconnected` (with the same 300 ms debounce as desktop).
  - WebHID errors are mapped to `HidException` (permission, not found, unsupported, invalid state, network, security, abort).
  - The `flutter_webhid` 0.3.0 sources are vendored under `lib/src/web/flutter_webhid/` (MIT license included) and wrapped by `lib/src/web/hid_web.dart`; they work in both JavaScript and Wasm web builds.
- Added the `web` platform to `pubspec.yaml` (with `flutter_web_plugins`) and web support to the example app (`example/web/`, "Request Device Access" button on Web).
- Added Web documentation to `README.md` / `README_cn.md`, including the acknowledgement for [ph-design/flutter_webhid](https://github.com/ph-design/flutter_webhid).

### Changed

- Re-added the platform stubs (`hid_web_stub.dart`, `hid_desktop_stub.dart`, `hid_android_stub.dart`); platform exports in `lib/src/platform_imports.dart` now use `dart.library.io` conditions so JS and Wasm web builds pick the stubs instead of desktop `dart:ffi` code.
- Bumped the package version to `0.1.8`; updated `README.md` and `README_cn.md` version references.

### Notes

- `environment.sdk` stays `>=3.2.0`, but the web implementation uses `extension type` / `dart:js_interop` and needs Dart 3.3+ to compile for Web (the vendored interop file opts in with `// @dart=3.3`).

---

## [0.1.7] - 2026-11-19

### Fixed

- **Example app failed to resolve dependencies on Dart 3.12**: `material_ui ^1.11.1` (pulled in by PR #12) requires Dart SDK `^3.13.0`, so `flutter pub get` failed on Dart 3.12. Migrated `example/lib/main.dart` to import `package:material_ui/material_ui.dart` and pinned `material_ui` to `^1.2.0`, the newest version compatible with Dart 3.12. Regenerated `example/pubspec.lock`.
- **macOS Swift Package Manager build failed on the declared deployment target**: `Hid4flutterPlugin.swift` used `kIOMainPortDefault`, which is only available from macOS 12.0, while the plugin declares macOS 10.13 as its deployment target. The SPM path therefore failed to compile. The call is now guarded with `#available(macOS 12.0, *)`, falling back to `kIOMasterPortDefault` on older systems. Thanks to [@appdev-thermoworks](https://github.com/appdev-thermoworks) for the fix.

### Changed

- Updated `macos/hid_tool.podspec` to depend on the hidapi `0.16.0` pod (previously `0.15.0`), so CocoaPods and Swift Package Manager consumers use the same hidapi version.
- Updated the hidapi version notes in `README.md` and `README_cn.md` to consistently reference `0.16.0`.
- **The macOS example app now uses CocoaPods again**: reintroduced `example/macos/Podfile`, `Podfile.lock`, the `Pods/Target Support Files` xcconfig includes, and the Xcode project/workspace entries (these were removed in 0.1.6 when the example moved to SPM). `example/pubspec.lock` now records hid_tool `0.1.7`. The plugin itself still supports both CocoaPods and Swift Package Manager.
- Bumped the package version to `0.1.7`.

---

## [0.1.6] - 2026-11-19

### Changed

- **Upgraded vendored hidapi from `0.15.0` to `0.16.0`** across all platforms. Windows and Linux consume the updated sources in `third_party/hidapi`; macOS now has its own copy at `macos/hid_tool/hidapi`, with `Hid4flutterPlugin.swift` updated for the new API.
- **Removed the `macos/hid_tool/third_party/hidapi` symlink** added in 0.1.5. The hidapi sources are now vendored directly inside the plugin and built by `macos/hid_tool/Package.swift` as a local Swift package target (product `hidapi`, dynamic, linked with IOKit and CoreFoundation). This makes the published package self-contained and avoids symlink handling problems when packaging on Windows.
- **The macOS example app now uses Swift Package Manager**: removed `example/macos/Podfile` and `Podfile.lock` and updated the Xcode project/schemes accordingly. CocoaPods consumers can still use the plugin through `macos/hid_tool.podspec`.
- Bumped the package version to `0.1.6`; updated `README.md` and `README_cn.md` version references and hidapi version notes.

---

## [0.1.5] - 2026-11-16

### Fixed

- **macOS Swift Package Manager: hidapi could not be resolved**: `macos/hid_tool/Package.swift` pointed at the vendored hidapi through `../../third_party/hidapi`, a path outside the plugin's own directory. hidapi is now also reachable from inside the plugin through the symlink `macos/hid_tool/third_party/hidapi` → `../../../third_party/hidapi`, and `Package.swift` references it as `third_party/hidapi`, so the dependency stays within the plugin directory. `Package.swift` was reformatted (2-space indent, trailing commas) in the same change. Thanks to [@jonafeucht](https://github.com/jonafeucht) for the fix.

### Changed

- Raised dependency floors:
  - `ffi`: `^2.1.0` → `^2.2.0`
  - `plugin_platform_interface`: `^2.0.2` → `^2.1.8`
  - `flutter_lints` (dev): `^2.0.0` → `^6.0.0`
- Added `analyzer.exclude` entries to `analysis_options.yaml` and `example/analysis_options.yaml`, so `flutter analyze` no longer walks the generated build output and the native platform directories (`build/`, `android/`, `windows/`, `macos/`, `linux/`, plus `ios/` in the example).
- Updated `README.md` and `README_cn.md` version references to `0.1.5`.

---

## [0.1.4] - 2026-10-06

### Added

- **macOS Swift Package Manager support**: The macOS plugin can now be consumed both by apps that still use CocoaPods and by apps that have migrated to Swift Package Manager. Previously only a podspec was shipped, so apps with CocoaPods disabled reported `The following plugins do not support Swift Package Manager for macos: - hid_tool`.
  - Added `macos/hid_tool/Package.swift` and moved the Swift plugin class to `macos/hid_tool/Sources/hid_tool/`, the layout Swift Package Manager requires. `macos/hid_tool.podspec` now points at the new location, so the CocoaPods integration keeps working unchanged.
  - Added `third_party/hidapi/Package.swift` to build the already vendored hidapi sources as a local Swift package, because Swift Package Manager cannot consume CocoaPods dependencies. The product is declared dynamic on purpose: the Dart side resolves the hidapi symbols from the running process via `DynamicLibrary.executable()`, so the symbols must live in a loaded image even though no native code references them.
  - The Swift Package Manager path requires Flutter `3.41` or later, because it depends on the generated `FlutterFramework` package. CocoaPods (still the default before Flutter `3.44`) is unaffected.
  - Thanks to [@appdev-thermoworks](https://github.com/appdev-thermoworks) for the contribution.

### Fixed

- **Infinite loop in `Hid.getDevices()` when filtering by `usagePage` or `usage`**: The enumeration loop in `lib/src/desktop/hid_desktop.dart` only advanced the linked-list cursor on the non-filtered path. When a device did not match `usagePage` or `usage`, the `continue` statement jumped back to the loop condition without moving on to the next item, so the same device was re-evaluated forever and the call never returned. The cursor is now advanced (`current = info.next`) before skipping. Thanks to [@sufu777](https://github.com/sufu777) for the fix.

### Changed

- Updated `README.md` and `README_cn.md`: version references updated to `0.1.4`, and the macOS installation notes now document both the CocoaPods and the Swift Package Manager integration.

---

## [0.1.3] - 2026-08-19

### Changed

- **Lowered minimum Dart SDK version from `3.5.0` to `3.2.0`**: The plugin now supports Flutter `3.16.0` and later.
- Updated `README.md` and `README_cn.md`: version references updated to `0.1.3`, added minimum SDK requirements to the Installation section.

### Removed

- **Web platform support**: Removed the experimental WebHID implementation (`lib/src/web/`). The plugin no longer declares the `web` platform in `pubspec.yaml`, and the `web` and `flutter_web_plugins` dependencies have been removed.
  - **Breaking**: Removed `Hid.requestDevice()` and `Hid.isWebHIDSupported` (Web-only APIs). Web support may be re-added in a future release (see Roadmap).
- Removed the now-unused platform stub files (`hid_web_stub.dart`, `hid_desktop_stub.dart`, `hid_android_stub.dart`) that only existed for conditional Web builds.

---

## [0.1.2] - 2026-08-06

### Fixed

- **Linux compilation error on Fedora 44 with Flutter 3.41.9**: Fixed compilation error `use of undeclared identifier 'fl_method_channel_get_name'` in `linux/hid_tool_plugin.cc`. The `send_device_event` function was unnecessarily constructing a `FlMethodCall` object using `fl_method_channel_get_name()` and `fl_method_channel_get_codec()`, which are not available in newer Flutter Linux embedder versions. Simplified to call `fl_method_channel_invoke_method()` directly instead. Thanks to [@ctrlVnt](https://github.com/ctrlVnt) for the fix.

---
 
## [0.1.1] - 2026-06-16

### Fixed

- **Device event listening UI freeze**: Fixed severe UI lag when USB cable is loose, causing rapid device connect/disconnect events to flood the event pipeline. Added three-layer debounce (native C++, Dart plugin, example app) with 300ms window to prevent duplicate events from overwhelming the platform thread.
  - Windows native layer: Device notifications are now registered only after `startListening()` is called, `IsHidDevice()` tightened to match only canonical `HID#`/`HID\` paths, and `ShouldForwardEvent()` suppresses duplicate events within 300ms.
  - Dart plugin layer: Added defensive debounce in `HidDeviceEvents` MethodCallHandler to catch any duplicates that slip through the native layer.
  - Example app: Replaced per-event `_loadConnectedDevices()` (heavy `hid_enumerate` FFI call) with debounced `_scheduleDeviceRefresh()`.
- **wchar_t encoding on macOS/Linux**: Fixed device names (manufacturer, product name, serial number) only showing the first character on non-Windows platforms. The root cause was that `wchar_t` is 4 bytes (UTF-32) on macOS/Linux/Android but was being read as UTF-16, causing the first null byte (0x0000) to be treated as a string terminator. Now correctly reads `wchar_t*` as UTF-32LE on non-Windows platforms.
- **HidException toString()**: Added `toString()` override to `HidException` so error messages are properly displayed instead of showing `Instance of 'HidException'`.
- **Example app - initState native call**: Fixed `setState() or markNeedsBuild() called during build` assertion errors in the example app. Calling `Hid.getDevices()` in `initState()` triggers native FFI calls that dispatch platform messages during the build phase. Both `DeviceListScreenState` and `_DeviceDetailDialogState` now defer native calls until after the first frame using `WidgetsBinding.instance.addPostFrameCallback`.
- **macOS sandbox entitlement**: Added `com.apple.security.device.usb` entitlement to the example app's `DebugProfile.entitlements` and `Release.entitlements`. Without this, macOS App Sandbox blocks HID device access, causing `hid_get_report_descriptor` and other operations to fail.

### Changed

- Updated `README.md` and `README_cn.md` with macOS App Sandbox USB entitlement documentation.
- Updated Known Issues sections in both READMEs to reflect current state.

---

## [0.1.0] - 2026-06-11

### Added

- Added Android HID support using MethodChannel and Android USB HID APIs

### Changed

- Updated package version to `0.1.0`
- Enhanced `Hid` class with platform registration logic
- Updated `README.md` and `README_cn.md` with updated platform documentation and version examples for `0.1.0`

### Fixed

- Removed legacy Android source package directories under `com/github/vinsfortunato/hid_tool`

---

## [0.0.8] - 2026-04-03

### Changed

- Separated documentation into English (README.md, CHANGELOG.md) and Chinese (README_cn.md, CHANGELOG_cn.md) files
- Added Contribution section to README.md
- Updated version numbers in documentation to 0.0.8

### Improved

- **extensions.dart**: Replaced custom pointer-to-string conversion with `ffi` package's built-in `Utf8` and `Utf16` methods for better efficiency
- **hid_report_descriptor_parser.dart**: Removed duplicate code in size type handling (simplified from 8 lines to 1 line)
- **hid_device_desktop.dart**: 
  - Changed TODO comments to descriptive notes about expected behavior for partial writes
  - Increased input stream polling interval from 100 microseconds to 1 millisecond for better power efficiency
  - Removed unnecessary variable initialization in `inputStream()` method

---

## [0.0.7] - 2026-03-30

### Fixed

- Fixed macOS build error "cannot find 'kIOHIDDevicePathKey' in scope" by defining the constant manually
- Added `kIOHIDDevicePathKey` constant declaration in Swift file since IOKit submodules cannot be imported directly

---

## [0.0.6] - 2026-03-30

### Fixed

- Fixed macOS build error "no such module 'IOKit.hid.IOHIDLib'" by removing invalid import statements
- Added `IOKit` framework to macOS podspec for proper linking
- Updated macOS minimum deployment target to 10.13 (Xcode compatible version)
- Fixed Windows compilation errors:
  - GUID redefinition error in `hid_tool_plugin.cpp`
  - MethodChannel `InvokeMethod` type mismatch for device events
- Added `.claude/` to `.gitignore` to prevent Claude Code settings from being committed

### Changed

- Updated all platform implementations to ensure consistent build experience

---

## [0.0.5] - 2026-03-30

### Added

- Added `.gitignore` entry for `.claude/` directory

### Changed

- Improved macOS device event listening implementation
- Updated device event listening to start only when explicitly called

---

## [0.0.4] - 2026-03-30

### Added

- Added `getReportDescriptor()` method to get and parse the HID report descriptor from the device (requires hidapi 0.14.0+)
- Added `HidReportDescriptor` class to represent parsed report descriptor with collections and report items
- Added `HidCollection` class to represent HID collections with nested structure support
- Added `HidReportItem` class to represent input/output/feature report items with full descriptor information
- Added `HidReportType` enum for report type identification
- Added `HidReportDescriptorParser` class to parse raw descriptor bytes into structured objects
- Added `HidDeviceEvents` class for listening to device connection/disconnection events on Windows, macOS, and Linux
- Added `HidDeviceEvent` class to represent a device connection/disconnection event with path, vendor ID, and product ID
- Added `Hid.startListening()` and `Hid.stopListening()` methods for managing device event listeners
- Implemented Windows platform device notification using `RegisterDeviceNotification` API
- Implemented macOS platform device notification using IOKit framework
- Implemented Linux platform device notification using udev/netlink

### Changed

- Updated README.md with documentation and examples for the new report descriptor API
- Updated README.md with documentation and examples for device event listening API

---

## [0.0.3] - 2026-03-27

- Fixed CMake configuration to properly link hidapi on MacOS

## [0.0.2] - 2026-03-27

- Fixed CMake configuration to properly link hidapi on Windows

## [0.0.1] - 2026-03-26

### Added

- Added `sendOutputReport` method using hidapi 0.15.0's new `hid_send_output_report()` function
- Added `hid_read_error()` function binding for better error handling
- Initial release of `hid_tool` (renamed from `hid4flutter`)

### Changed

- Upgraded hidapi to version 0.15.0
- Renamed package from `hid4flutter` to `hid_tool`
- Updated all platform implementations to use new naming convention
- Updated CMake configuration to use modern version syntax

---

## [0.1.3] - 2026-03-26 (Unreleased)

### Added

- Added `sendOutputReport` method using hidapi 0.15.0's new `hid_send_output_report()` function
- Added `hid_read_error()` function binding for better error handling

### Changed

- Upgraded hidapi to version 0.15.0
- Renamed package from `hid4flutter` to `hid_tool`

---

## [0.1.2] - 2026-03-26

### Fixed

- Remove CMake warning when building on Windows

### Changed

- Use git submodule to download hidapi sources on Windows
- Improve code quality

---

## [0.1.1]

### Fixed

- Fix macOS podspec summary and description
- Fix test to clear pub publish warnings

---

## [0.1.0]

### Added

- Support for macOS platform
- Support for Linux platform
- Add filters to `Hid.getDevices(...)` method
- Add a working flutter example application in /example/
- Add `inputStream()` method to `HidDevice` to get a stream of bytes received from the device as part of an input report

### Changed

- Upgrade used hidapi version to `0.14.0`
- Remove `Hid.init()` and `Hid.exit()` methods. Resources are now freed automatically when all devices get closed
- Change property `product` to `productName` in `HidDevice` class
- Improve API naming and usage
- Improve documentation
- Remove android from apparently supported platforms in pubspec since it is still not supported

### Fixed

- Compile hidapi on windows instead of bundling pre-compiled dylibs
- Remove unused/unnecessary native code
- Fix pointer of Char/WChar to String conversions
- Fix input report receiving implementation on desktop platforms

---

## [0.0.1]

### Added

- Initial release

**Note:** As of now, `hid4flutter` is only supported on Windows. Support for other platforms will be added in future releases.
