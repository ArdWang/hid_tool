/// HID connection event wrapper.
///
/// Carries the connected/disconnected device and the event type.

import 'device.dart';
import 'interop/js_interop.dart';

class ConnectionEvent {
  /// The underlying JavaScript event object.
  final JSConnectionEvent _jsEvent;

  /// The device that was connected or disconnected.
  late final Device device;

  /// Creates a [ConnectionEvent] from a JavaScript ConnectionEvent.
  ConnectionEvent.fromJS(this._jsEvent) {
    device = Device.fromJS(_jsEvent.device);
  }

  /// The type of event ('connect' or 'disconnect').
  String get type => _jsEvent.type;

  @override
  String toString() {
    return 'ConnectionEvent(type: $type, device: $device)';
  }
}
