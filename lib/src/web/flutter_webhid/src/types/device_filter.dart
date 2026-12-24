import 'dart:js_interop';

import '../interop/js_interop.dart';

/// One WebHID device filter. Each field is an unsigned 16-bit value.
///
/// A request must include [vendorId] with [productId] and [usagePage] with
/// [usage]. RequestOptions checks these combinations when building the request.
class DeviceFilter {
  /// The USB vendor ID.
  final int? vendorId;

  /// The USB product ID.
  final int? productId;

  /// The HID usage page.
  final int? usagePage;

  /// The HID usage on [usagePage].
  final int? usage;

  /// Throws [ArgumentError] for values outside the range 0 through 65535.
  DeviceFilter({this.vendorId, this.productId, this.usagePage, this.usage}) {
    _validateRange(vendorId, 'vendorId');
    _validateRange(productId, 'productId');
    _validateRange(usagePage, 'usagePage');
    _validateRange(usage, 'usage');
  }

  static void _validateRange(int? value, String name) {
    if (value != null && (value < 0 || value > 0xffff)) {
      throw ArgumentError.value(value, name, 'must be between 0 and 65535');
    }
  }

  /// Converts this filter to a JavaScript object for use with the WebHID API.
  JSDeviceFilter toJS() {
    final map = <String, Object?>{};
    if (vendorId != null) map['vendorId'] = vendorId;
    if (productId != null) map['productId'] = productId;
    if (usagePage != null) map['usagePage'] = usagePage;
    if (usage != null) map['usage'] = usage;

    return map.jsify() as JSDeviceFilter;
  }

  @override
  String toString() {
    final parts = <String>[];
    if (vendorId != null) {
      parts.add('vendorId: 0x${vendorId!.toRadixString(16)}');
    }
    if (productId != null) {
      parts.add('productId: 0x${productId!.toRadixString(16)}');
    }
    if (usagePage != null) {
      parts.add('usagePage: 0x${usagePage!.toRadixString(16)}');
    }
    if (usage != null) {
      parts.add('usage: 0x${usage!.toRadixString(16)}');
    }
    return 'DeviceFilter(${parts.join(', ')})';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is DeviceFilter &&
        other.vendorId == vendorId &&
        other.productId == productId &&
        other.usagePage == usagePage &&
        other.usage == usage;
  }

  @override
  int get hashCode {
    return Object.hash(vendorId, productId, usagePage, usage);
  }
}
