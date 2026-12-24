import 'dart:js_interop';

import '../interop/js_interop.dart';
import '../utils/collection_utils.dart';
import 'device_filter.dart';

/// Immutable options for the WebHID device chooser.
class RequestOptions {
  /// Matching any filter makes a device eligible for selection.
  /// An empty list matches all devices allowed by the browser.
  final List<DeviceFilter> filters;

  /// Devices matching any exclusion are hidden even if they match [filters].
  final List<DeviceFilter>? exclusionFilters;

  /// Takes a read-only snapshot of each supplied list.
  ///
  /// Throws [ArgumentError] for an empty [exclusionFilters] list, an empty
  /// filter, a product ID without a vendor ID, or a usage without a usage page.
  /// Use `RequestOptions()` to request all eligible devices.
  RequestOptions({
    List<DeviceFilter> filters = const [],
    List<DeviceFilter>? exclusionFilters,
  })  : filters = List.unmodifiable(filters),
        exclusionFilters = exclusionFilters == null
            ? null
            : List.unmodifiable(exclusionFilters) {
    _validate(this.filters, 'filters');
    final excluded = this.exclusionFilters;
    if (excluded != null) {
      if (excluded.isEmpty) {
        throw ArgumentError.value(
            excluded, 'exclusionFilters', 'must not be empty');
      }
      _validate(excluded, 'exclusionFilters');
    }
  }

  static void _validate(List<DeviceFilter> list, String name) {
    for (final (index, filter) in list.indexed) {
      final problem = switch (filter) {
        DeviceFilter(productId: != null, vendorId: null) =>
          'productId requires vendorId',
        DeviceFilter(usage: != null, usagePage: null) =>
          'usage requires usagePage',
        DeviceFilter(vendorId: null, usagePage: null) =>
          'filter must not be empty',
        _ => null,
      };
      if (problem != null) {
        throw ArgumentError.value(filter, '$name[$index]', problem);
      }
    }
  }

  /// Always includes `filters` and omits `exclusionFilters` when unspecified.
  JSRequestOptions toJS() {
    final included = filters.map((f) => f.toJS()).toList().toJS;
    final excluded = exclusionFilters;
    if (excluded == null) return JSRequestOptions(filters: included);
    return JSRequestOptions(
      filters: included,
      exclusionFilters: excluded.map((f) => f.toJS()).toList().toJS,
    );
  }

  @override
  String toString() {
    return 'RequestOptions('
        'filters: $filters, '
        'exclusionFilters: $exclusionFilters'
        ')';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is RequestOptions &&
        listEquals(other.filters, filters) &&
        listEquals(other.exclusionFilters, exclusionFilters);
  }

  @override
  int get hashCode {
    return Object.hash(
      Object.hashAll(filters),
      exclusionFilters != null ? Object.hashAll(exclusionFilters!) : null,
    );
  }
}
