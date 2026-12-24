/// Web platform implementation for HID devices.
///
/// This implementation is backed by the vendored `flutter_webhid` 0.3.0
/// sources (see `flutter_webhid/flutter_webhid.dart`), which wrap the
/// browser's WebHID API.
///
/// @nodoc (internal implementation - use hid_tool.dart instead)
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_web_plugins/flutter_web_plugins.dart';

import '../device_filter.dart';
import '../hid_device.dart';
import '../hid_device_events.dart';
import '../hid_exception.dart';
import '../hid_platform_interface.dart';
import 'flutter_webhid/flutter_webhid.dart' as webhid;

/// Web platform implementation of [HidPlatform].
class HidWeb extends HidPlatform {
  HidWeb._(this._client);

  /// The underlying WebHID client.
  final webhid.WebHID _client;

  StreamSubscription<webhid.ConnectionEvent>? _connectSubscription;
  StreamSubscription<webhid.ConnectionEvent>? _disconnectSubscription;

  /// Register this platform implementation.
  static void registerWith(Registrar registrar) {
    final client = webhid.WebHID.instance;
    if (client != null) {
      HidPlatform.instance = HidWeb._(client);
    }
  }

  /// Checks if the WebHID API is available.
  static bool get isSupported => webhid.WebHID.isSupported;

  @override
  Future<List<HidDevice>> getDevices({
    int? vendorId,
    int? productId,
    int? usagePage,
    int? usage,
  }) async {
    try {
      final devices = await _client.getDevices();
      final result = <HidDevice>[];

      for (final device in devices) {
        final hidDevice = HidDeviceWeb._(device);
        if (vendorId != null && hidDevice.vendorId != vendorId) continue;
        if (productId != null && hidDevice.productId != productId) continue;
        if (usagePage != null && hidDevice.usagePage != usagePage) continue;
        if (usage != null && hidDevice.usage != usage) continue;
        result.add(hidDevice);
      }

      return result;
    } on webhid.HIDException catch (error) {
      throw _toHidException(error, 'Failed to get devices');
    }
  }

  /// Request device access from the user.
  ///
  /// This shows a browser permission dialog.
  Future<List<HidDevice>> requestDevice({
    List<DeviceFilter>? filters,
  }) async {
    try {
      final options = webhid.RequestOptions(
        filters: [
          for (final filter in filters ?? const <DeviceFilter>[])
            webhid.DeviceFilter(
              vendorId: filter.vendorId,
              productId: filter.productId,
              usagePage: filter.usagePage,
              usage: filter.usage,
            ),
        ],
      );

      final devices = await _client.requestDevice(options);
      return devices.map((device) => HidDeviceWeb._(device)).toList();
    } on webhid.HIDException catch (error) {
      throw _toHidException(error, 'requestDevice');
    }
  }

  @override
  Future<void> startListening() async {
    _connectSubscription ??= _client.onConnect.listen((event) {
      final device = HidDeviceWeb._(event.device);
      HidDeviceEvents.emitConnected(HidDeviceEvent(
        path: device.path,
        vendorId: device.vendorId,
        productId: device.productId,
      ));
    });
    _disconnectSubscription ??= _client.onDisconnect.listen((event) {
      final device = HidDeviceWeb._(event.device);
      HidDeviceEvents.emitDisconnected(HidDeviceEvent(
        path: device.path,
        vendorId: device.vendorId,
        productId: device.productId,
      ));
    });
  }

  @override
  Future<void> stopListening() async {
    await _connectSubscription?.cancel();
    _connectSubscription = null;
    await _disconnectSubscription?.cancel();
    _disconnectSubscription = null;
  }
}

/// Maps a flutter_webhid error to a [HidException].
HidException _toHidException(webhid.HIDException error, String context) {
  final String reason = switch (error) {
    webhid.PermissionDeniedException() => 'Permission denied',
    webhid.DeviceNotFoundException() => 'Device not found',
    webhid.NotSupportedException() => 'Not supported',
    webhid.InvalidStateException() => 'Invalid state',
    webhid.NetworkException() => 'Network error',
    webhid.SecurityException() => 'Security error',
    webhid.AbortException() => 'Operation aborted',
    _ => error.message,
  };
  return HidException('$context: $reason');
}

/// Web HID device implementation.
class HidDeviceWeb extends HidDevice {
  HidDeviceWeb._(this._device);

  final webhid.Device _device;

  webhid.CollectionInfo? get _primaryCollection {
    final collections = _device.collections;
    return collections.isEmpty ? null : collections.first;
  }

  @override
  String get id => 'web_${_device.vendorId}_${_device.productId}';

  @override
  String get path => 'web:${_device.vendorId}:${_device.productId}';

  @override
  int get vendorId => _device.vendorId;

  @override
  int get productId => _device.productId;

  @override
  String get serialNumber => '';

  @override
  int get releaseNumber => 0;

  @override
  String get manufacturer => '';

  @override
  String get productName => _device.productName;

  @override
  int get usagePage => _primaryCollection?.usagePage ?? 0;

  @override
  int get usage => _primaryCollection?.usage ?? 0;

  @override
  int get interfaceNumber => 0;

  @override
  int get busType => 0x03; // USB

  @override
  bool get isOpen => _device.opened;

  @override
  Future<HidReportDescriptor> getReportDescriptor() async {
    if (!isOpen) {
      throw StateError('Device must be opened first');
    }

    final collections = <HidCollection>[];
    final inputs = <HidReportItem>[];
    final outputs = <HidReportItem>[];
    final features = <HidReportItem>[];

    for (final collection in _device.collections) {
      collections.add(
        _collectionFrom(collection, inputs, outputs, features),
      );
    }

    return HidReportDescriptor(
      rawBytes: Uint8List(0),
      collections: collections,
      inputs: inputs,
      outputs: outputs,
      features: features,
    );
  }

  HidCollection _collectionFrom(
    webhid.CollectionInfo collection,
    List<HidReportItem> inputs,
    List<HidReportItem> outputs,
    List<HidReportItem> features,
  ) {
    final items = <HidReportItem>[];

    void addReports(
      List<webhid.ReportInfo>? reports,
      HidReportType type,
      List<HidReportItem> target,
    ) {
      if (reports == null) return;

      for (final report in reports) {
        var bitPosition = 0;
        for (final reportItem in report.items) {
          final item = HidReportItem(
            reportType: type,
            reportId: report.reportId,
            usagePage: collection.usagePage,
            usage: reportItem.isRange ? null : reportItem.usages?.firstOrNull,
            usageMinimum: reportItem.usageMinimum,
            usageMaximum: reportItem.usageMaximum,
            logicalMinimum: reportItem.logicalMinimum,
            logicalMaximum: reportItem.logicalMaximum,
            physicalMinimum: reportItem.physicalMinimum,
            physicalMaximum: reportItem.physicalMaximum,
            reportSize: reportItem.reportSize,
            reportCount: reportItem.reportCount,
            unitExponent: reportItem.unitExponent,
            unit: null,
            isArray: reportItem.isArray,
            isAbsolute: reportItem.isAbsolute,
            hasNull: reportItem.hasNull,
            isVariable: !reportItem.isConstant,
            bitPosition: bitPosition,
          );

          bitPosition += reportItem.reportSize * reportItem.reportCount;
          items.add(item);
          target.add(item);
        }
      }
    }

    addReports(collection.inputReports, HidReportType.input, inputs);
    addReports(collection.outputReports, HidReportType.output, outputs);
    addReports(collection.featureReports, HidReportType.feature, features);

    final children = collection.children
            ?.map((child) => _collectionFrom(child, inputs, outputs, features))
            .toList() ??
        <HidCollection>[];

    return HidCollection(
      usagePage: collection.usagePage,
      usage: collection.usage,
      collectionType: collection.type,
      children: children,
      items: items,
    );
  }

  @override
  Future<void> open() async {
    if (_device.opened) {
      throw StateError('Device is already open');
    }
    try {
      await _device.open();
    } on webhid.HIDException catch (error) {
      throw _toHidException(error, 'Failed to open device');
    }
  }

  @override
  Future<void> close() async {
    if (!_device.opened) {
      throw StateError('Device is not open');
    }
    try {
      await _device.close();
    } on webhid.HIDException catch (error) {
      throw _toHidException(error, 'Failed to close device');
    }
  }

  @override
  Stream<int> inputStream() {
    if (!isOpen) {
      throw StateError('Device is not open');
    }
    return _device.onInputReport.expand((event) => event.data);
  }

  @override
  Future<Uint8List> receiveReport(int reportLength, {Duration? timeout}) async {
    if (!isOpen) {
      throw StateError('Device is not open');
    }

    var result = inputStream().take(reportLength).toList();
    if (timeout != null) {
      result = result.timeout(timeout);
    }

    return Uint8List.fromList(await result);
  }

  @override
  Future<void> sendReport(Uint8List data, {int reportId = 0x00}) async {
    if (!isOpen) {
      throw StateError('Device is not open');
    }
    try {
      await _device.sendReport(reportId, data);
    } on webhid.HIDException catch (error) {
      throw _toHidException(error, 'Failed to send report');
    }
  }

  @override
  Future<void> sendOutputReport(Uint8List data, {int reportId = 0x00}) async {
    await sendReport(data, reportId: reportId);
  }

  @override
  Future<void> sendFeatureReport(Uint8List data, {int reportId = 0x00}) async {
    if (!isOpen) {
      throw StateError('Device is not open');
    }
    try {
      await _device.sendFeatureReport(reportId, data);
    } on webhid.HIDException catch (error) {
      throw _toHidException(error, 'Failed to send feature report');
    }
  }

  @override
  Future<Uint8List> receiveFeatureReport(
    int reportId, {
    int bufferSize = 1024,
  }) async {
    if (!isOpen) {
      throw StateError('Device is not open');
    }
    try {
      return await _device.receiveFeatureReport(reportId);
    } on webhid.HIDException catch (error) {
      throw _toHidException(error, 'Failed to receive feature report');
    }
  }

  @override
  Future<String> getIndexedString(int index, {int maxLength = 256}) async {
    throw UnsupportedError('getIndexedString is not supported on Web');
  }
}
