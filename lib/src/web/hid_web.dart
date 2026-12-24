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
  final label = switch (error) {
    webhid.PermissionDeniedException() => 'Permission denied',
    webhid.DeviceNotFoundException() => 'Device not found',
    webhid.NotSupportedException() => 'Not supported',
    webhid.InvalidStateException() => 'Invalid state',
    webhid.NetworkException() => 'Network error',
    webhid.SecurityException() => 'Security error',
    webhid.AbortException() => 'Operation aborted',
    _ => null,
  };
  final buffer = StringBuffer(context);
  if (label != null) buffer.write(': $label');
  if (error.name != null) buffer.write(' [${error.name}]');
  if (error.message.isNotEmpty && error.message != label) {
    buffer.write(': ${error.message}');
  }
  return HidException(buffer.toString());
}

/// Web HID device implementation.
class HidDeviceWeb extends HidDevice {
  HidDeviceWeb._(this._device);

  final webhid.Device _device;

  /// WebHID 的 inputreport 事件不会被浏览器排队：监听器不在时事件直接丢失。
  /// 因此从打开设备起就保持一个常驻订阅，把收到的报告先进队列，
  /// 等 [receiveReport] 来取，语义对齐桌面端 hidapi 的读队列。
  final List<Uint8List> _reportQueue = <Uint8List>[];
  Completer<Uint8List>? _reportWaiter;
  StreamSubscription<webhid.InputReportEvent>? _inputSubscription;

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
      _startInputBuffer();
    } on webhid.HIDException catch (error) {
      throw _toHidException(error, 'Failed to open device');
    }
  }

  void _startInputBuffer() {
    _inputSubscription ??= _device.onInputReport.listen(
      _onInputReport,
      onError: (Object error, StackTrace stackTrace) {
        _failWaiter(error, stackTrace);
      },
      onDone: () {
        _failWaiter(StateError('Device input stream closed'));
      },
    );
  }

  Future<void> _stopInputBuffer() async {
    final subscription = _inputSubscription;
    _inputSubscription = null;
    await subscription?.cancel();
    _reportQueue.clear();
    _failWaiter(StateError('Device is not open'));
  }

  void _onInputReport(webhid.InputReportEvent event) {
    // event.data 是浏览器给出的只读视图，复制一份再入队。
    final data = Uint8List.fromList(event.data);
    final waiter = _reportWaiter;
    if (waiter != null && !waiter.isCompleted) {
      _reportWaiter = null;
      waiter.complete(data);
    } else {
      _reportQueue.add(data);
      // 防止对端只发不读时队列无限增长
      if (_reportQueue.length > 64) {
        _reportQueue.removeAt(0);
      }
    }
  }

  void _failWaiter(Object error, [StackTrace? stackTrace]) {
    final waiter = _reportWaiter;
    _reportWaiter = null;
    if (waiter != null && !waiter.isCompleted) {
      waiter.completeError(error, stackTrace);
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
    } finally {
      await _stopInputBuffer();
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
    // 兼容旧调用路径：若设备不是经本类 open() 打开的，也补上常驻订阅。
    _startInputBuffer();

    // WebHID 的一次 inputreport 事件 = 一个完整报告（不含 Report ID）。
    // 不能像桌面端 stream 那样按字节 take(reportLength)：浏览器报告的负载
    // 可能只有 reportLength-1（Report ID 被剥离），逐字节凑数会一直等不到
    // 第 N 个字节直到超时，甚至把相邻两个报告拼在一起。
    final data = await _takeInputReport(timeout);
    if (reportLength > 0 && data.length > reportLength) {
      return Uint8List.fromList(data.sublist(0, reportLength));
    }
    return data;
  }

  Future<Uint8List> _takeInputReport(Duration? timeout) async {
    if (_reportQueue.isNotEmpty) {
      return _reportQueue.removeAt(0);
    }
    final completer = Completer<Uint8List>();
    _reportWaiter = completer;
    if (timeout == null) {
      return completer.future;
    }
    try {
      return await completer.future.timeout(timeout);
    } on TimeoutException {
      if (identical(_reportWaiter, completer)) {
        _reportWaiter = null;
      }
      rethrow;
    }
  }

  /// 设备报告描述符里是否声明了指定 ID 的输出报告。
  bool _hasOutputReport(int reportId) {
    for (final collection in _device.collections) {
      final reports = collection.outputReports;
      if (reports == null) continue;
      for (final report in reports) {
        if (report.reportId == reportId) return true;
      }
    }
    return false;
  }

  @override
  Future<void> sendReport(Uint8List data, {int reportId = 0x00}) async {
    if (!isOpen) {
      throw StateError('Device is not open');
    }
    var targetReportId = reportId;
    // 桌面端 hidapi 的写缓冲是 [reportId, ...data]；对于无编号报告
    // （描述符里只有 reportId=0）的设备，Windows 会把这个首字节当作
    // Report ID 占位，实际下发的是 data 本身。WebHID 会校验
    // has_report_id() 与 reportId != 0 是否一致，不一致直接报
    // "Failed to write the report"，所以这里改回 reportId=0 + data 原样。
    if (reportId != 0 &&
        !_hasOutputReport(reportId) &&
        _hasOutputReport(0)) {
      targetReportId = 0;
    }
    try {
      await _device.sendReport(targetReportId, data);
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
