# Vendored flutter_webhid 0.3.0

Unmodified copy of the `lib/` sources from the `flutter_webhid` 0.3.0 package
(published 2026-12-22), used by `lib/src/web/hid_web.dart` as hid_tool's
WebHID binding layer.

- Package: https://pub.dev/packages/flutter_webhid
- Repository: https://github.com/ph-design/flutter_webhid
- License: MIT (see [LICENSE](LICENSE))

When upgrading, replace this directory with the `lib/` contents of the newer
archive (keep the same layout so the imports in `flutter_webhid.dart` resolve).

## Local adjustments

hid_tool keeps `environment.sdk: '>=3.2.0 <4.0.0'`, so its default language
version is 3.2. Two comment-only tweaks keep the 0.3.0 sources compiling there:

- `src/interop/js_interop.dart` starts with `// @dart=3.3` (the `extension type`
  declarations require Dart 3.3+).
- `asUnmodifiableView()` in `src/input_report_event.dart` carries
  `// ignore: sdk_version_since`.
- The library files were also run through `dart format` so the package passes
  pub.dev's formatting checks.

Web builds therefore need Dart 3.3 or later in practice.
