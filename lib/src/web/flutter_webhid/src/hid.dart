import 'dart:js_interop';

import 'connection_event.dart';
import 'device.dart';
import 'errors.dart';
import 'interop/js_interop.dart';
import 'types/request_options.dart';

/// A client scoped to one component, backed by the browser's `navigator.hid`.
///
/// Clients own their hotplug listeners. Devices refer to shared browser handles.
/// See the [WebHID standard](https://hid.spec.whatwg.org/).
class WebHID {
  final JSHid _hid;
  HidEventStream<ConnectionEvent>? _connect;
  HidEventStream<ConnectionEvent>? _disconnect;
  bool _disposed = false;

  WebHID._(this._hid);

  /// Creates an independent client, or returns null when WebHID is unavailable.
  static WebHID? get instance {
    final hid = getNavigatorHid();
    return hid == null ? null : WebHID._(hid);
  }

  /// Whether the browser exposes WebHID. The document's policy may still deny access.
  static bool get isSupported => getNavigatorHid() != null;

  /// Whether the browser exposes the chooser method in this execution context.
  /// Requesting a device additionally requires a transient user activation.
  bool get canRequestDevice => _hid.hasMethod('requestDevice');

  void _ensureActive(String operation) {
    if (_disposed) {
      throw InvalidStateException('This WebHID client was disposed.',
          operation: operation);
    }
  }

  /// Shows the chooser immediately. Call from a user gesture in a window.
  ///
  /// Cancellation returns an empty list. A single physical device may expose
  /// multiple interfaces. Check their collections before choosing one.
  Future<List<Device>> requestDevice(RequestOptions options) =>
      _devices('requestDevice', () => _hid.requestDevice(options.toJS()));

  /// Enumerates connected interfaces already authorized for this origin.
  Future<List<Device>> getDevices() =>
      _devices('getDevices', () => _hid.getDevices());

  Future<List<Device>> _devices(
      String operation, JSPromise<JSArray<JSDevice>> Function() request) async {
    _ensureActive(operation);
    if (!_hid.hasMethod(operation)) {
      throw NotSupportedException('Browser does not expose $operation.',
          operation: operation);
    }
    try {
      final devices = await request().toDart;
      return devices.toDart.map(Device.fromJS).toList();
    } catch (e, stack) {
      Error.throwWithStackTrace(browserFailure(e, stack, operation), stack);
    }
  }

  HidEventStream<ConnectionEvent> _events(String type) => HidEventStream(
        _hid,
        type,
        (event) => ConnectionEvent.fromJS(event as JSConnectionEvent),
      );

  /// Reports newly connected interfaces visible to this origin.
  Stream<ConnectionEvent> get onConnect {
    _ensureActive('onConnect');
    return (_connect ??= _events('connect')).stream;
  }

  /// Reports disconnected interfaces that were visible to this origin.
  Stream<ConnectionEvent> get onDisconnect {
    _ensureActive('onDisconnect');
    return (_disconnect ??= _events('disconnect')).stream;
  }

  /// Permanently ends this client's event streams. Safe to call repeatedly.
  ///
  /// Requests already sent to the browser may finish. Devices, grants and
  /// other clients are unaffected. New operations throw [InvalidStateException].
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _connect?.close();
    _disconnect?.close();
    _connect = null;
    _disconnect = null;
  }
}
