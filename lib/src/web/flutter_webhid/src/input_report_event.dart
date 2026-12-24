import 'dart:typed_data';

import 'device.dart';
import 'interop/js_interop.dart';

/// A single input report, shared by the listeners of [Device.onInputReport].
class InputReportEvent {
  /// The device that sent the input report.
  final Device device;

  /// The report ID, or 0 if the device does not use report IDs.
  final int reportId;

  /// A read-only snapshot of the payload without the report ID.
  ///
  /// Use `Uint8List.fromList(event.data)` for a writable copy.
  final Uint8List data;

  /// Captures the payload at dispatch, before another native listener can
  /// change the original DataView.
  InputReportEvent.fromJS(JSInputReportEvent event)
      : device = Device.fromJS(event.device),
        reportId = event.reportId,
        // ignore: sdk_version_since
        data = event.data.toUint8List().asUnmodifiableView();

  @override
  String toString() {
    return 'InputReportEvent('
        'device: ${device.productName}, '
        'reportId: $reportId, '
        'dataLength: ${data.length} bytes'
        ')';
  }
}
