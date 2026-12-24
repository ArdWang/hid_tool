import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'errors.dart';
import 'input_report_event.dart';
import 'interop/js_interop.dart';
import 'types/collection_info.dart';

/// A single native HID interface shared by all clients in this Dart runtime.
///
/// Keep one lifecycle owner for each interface. Consumers can subscribe and
/// cancel independently. Closing the interface affects all its consumers.
class Device {
  static final _cache = DeviceCache();
  final JSDevice _native;
  HidEventStream<InputReportEvent>? _input;
  String? _transition;
  bool _disconnected = false;
  final _pending = <void Function(String)>{};
  JSHid? _watching;

  Device._(this._native);

  /// Wraps the given native HIDDevice. Rediscovery of the same native object
  /// shares its input stream, lifecycle and pending operations.
  factory Device.fromJS(JSDevice native) {
    final cached = _cache.get(native);
    if (cached != null) return cached.toDart as Device;
    final device = Device._(native);
    _cache.set(native, device.toJSBox);
    return device;
  }

  /// Whether the interface is currently open.
  bool get opened => !_disconnected && _native.opened;

  /// USB vendor ID.
  int get vendorId => _native.vendorId;

  /// USB product ID.
  int get productId => _native.productId;

  /// Product label from the device.
  String get productName => _native.productName;

  /// Snapshot of the collections exposed by the browser.
  List<CollectionInfo> get collections =>
      _native.collections.toDart.map(CollectionInfo.fromJS).toList();

  /// Whether this browser provides the permission revocation method.
  bool get canForget => _native.hasMethod('forget');

  late final JSFunction _onDisconnect = ((JSConnectionEvent event) {
    if (event.device == _native) {
      _disconnected = true;
      _endSession('Device disconnected');
    }
  }).toJS;

  // Never retain an idle wrapper through a listener on navigator.hid.
  void _updateWatch() {
    final needed = _pending.isNotEmpty || (_input?.hasListener ?? false);
    if (needed && _watching == null) {
      final hid = getNavigatorHid();
      if (hid == null) return;
      hid.addEventListener('disconnect', _onDisconnect);
      _watching = hid;
    } else if (!needed && _watching != null) {
      _watching!.removeEventListener('disconnect', _onDisconnect);
      _watching = null;
    }
  }

  void _endSession(String reason) {
    final previous = _input;
    _input = null;
    previous?.close();
    for (final abort in _pending) {
      abort(reason);
    }
    _updateWatch();
  }

  /// Opens this interface. Overlapping lifecycle operations fail immediately.
  Future<void> open() => _invoke('open', () async {
        await _native.open().toDart;
      });

  /// Ends this session on success. A subsequent [open] gets a fresh stream.
  /// A failed close keeps existing subscriptions intact.
  Future<void> close() => _invoke('close', () async {
        await _native.close().toDart;
      });

  /// Revokes the browser's grant, potentially for every interface on this
  /// physical device. Other interfaces should be closed by their owners first.
  Future<void> forget() => _invoke('forget', () async {
        await _native.forget().toDart;
      });

  /// Writes exactly the bytes in [data]. Supply zero for an unnumbered report.
  Future<void> sendReport(int reportId, Uint8List data) =>
      _invoke('sendReport', () async {
        await _native.sendReport(reportId, data.toJS).toDart;
      }, reportId: reportId, data: data);

  /// Writes a feature report. The ID is separate from the payload.
  Future<void> sendFeatureReport(int reportId, Uint8List data) =>
      _invoke('sendFeatureReport', () async {
        await _native.sendFeatureReport(reportId, data.toJS).toDart;
      }, reportId: reportId, data: data);

  /// Returns all bytes provided by the browser, including a possible ID prefix.
  Future<Uint8List> receiveFeatureReport(int reportId) =>
      _invoke('receiveFeatureReport', () async {
        final view = await _native.receiveFeatureReport(reportId).toDart;
        return view.toUint8List();
      }, reportId: reportId);

  /// Broadcasts input with a separate ID. Successful close, forget or an
  /// observed disconnect ends the stream even if a subscriber is paused.
  Stream<InputReportEvent> get onInputReport {
    _input ??= HidEventStream(
      _native,
      'inputreport',
      (event) => InputReportEvent.fromJS(event as JSInputReportEvent),
      onListeningChanged: _updateWatch,
    );
    return _input!.stream;
  }

  Future<T> _invoke<T>(String operation, Future<T> Function() action,
      {int? reportId, Uint8List? data}) async {
    DeviceException failure(String name, String message) =>
        DeviceException(message,
            name: name,
            operation: operation,
            reportId: reportId,
            stackTrace: StackTrace.current);

    if (_transition != null) {
      throw failure(
          'InvalidStateError', '$_transition is already in progress.');
    }
    if (operation == 'open' && opened) {
      throw failure('InvalidStateError', 'Device is already open.');
    }
    if (reportId != null) {
      if (!opened) throw failure('InvalidStateError', 'Device must be opened.');
      if (reportId < 0 || reportId > 255) {
        throw failure('RangeError', 'Invalid report ID: $reportId');
      }
      if (data != null && data.isEmpty) {
        throw failure('TypeError', 'Report data cannot be empty.');
      }
    }
    if (!_native.hasMethod(operation)) {
      throw failure('NotSupportedError', 'Browser does not expose $operation.');
    }

    // Report operations can overlap. Lifecycle changes exclude new operations.
    // The browser can still settle a promise after its Dart caller was aborted.
    final result = Completer<T>();
    void abort(String reason) {
      if (!result.isCompleted) {
        final error = failure('AbortError', reason);
        result.completeError(error, error.stackTrace);
      }
    }

    if (reportId == null) _transition = operation;
    _pending.add(abort);
    try {
      _updateWatch();
      unawaited(Future<T>.sync(action).then<void>((value) {
        if (!result.isCompleted) result.complete(value);
      }, onError: (Object e, StackTrace stack) {
        if (!result.isCompleted) {
          result.completeError(
              browserFailure(e, stack, operation,
                  device: true, reportId: reportId),
              stack);
        }
      }));
      final value = await result.future;
      if (operation == 'open') _disconnected = false;
      if (operation == 'close' || operation == 'forget') {
        _endSession('Session ended by $operation');
      }
      return value;
    } finally {
      _pending.remove(abort);
      if (reportId == null) _transition = null;
      _updateWatch();
    }
  }

  @override
  String toString() => 'Device(vendorId: 0x${vendorId.toRadixString(16)}, '
      'productId: 0x${productId.toRadixString(16)}, '
      'productName: $productName, opened: $opened)';
}
