import 'interop/js_interop.dart';

/// Structured error shared by discovery, permission and device operations.
///
/// Branch on [name] and [operation]. Browser messages vary by locale.
class HIDException implements Exception {
  /// Message from the browser, or a description of a local validation failure.
  final String message;

  /// Exact browser error name, or a local error code such as `RangeError`.
  final String? name;

  /// Method that failed, e.g. `requestDevice`, `open` or `sendReport`.
  final String? operation;

  /// Original rejection or thrown object, when available.
  final Object? cause;

  /// Stack at the interop boundary, when available.
  final StackTrace? stackTrace;

  /// Retains the original positional constructor.
  const HIDException(String message, [String? name])
      : this._(message, name: name);

  const HIDException._(this.message,
      {this.name, this.operation, this.cause, this.stackTrace});

  @override
  String toString() {
    final label = this is DeviceException ? 'DeviceException' : 'HIDException';
    return '$label${name == null ? '' : ' [$name]'}${operation == null ? '' : ' $operation'}: $message';
  }
}

/// A device lifecycle, validation or transfer failure.
///
/// A browser `NotAllowedError` can also mean that a write failed. Do not retry
/// configuration writes based on the error name alone.
class DeviceException extends HIDException {
  /// Requested ID for a report operation, including an invalid ID.
  final int? reportId;

  const DeviceException(
    super.message, {
    super.name,
    super.operation,
    super.cause,
    super.stackTrace,
    this.reportId,
  }) : super._();
}

/// The browser denied an operation. This can also indicate an I/O failure.
class PermissionDeniedException extends HIDException {
  const PermissionDeniedException(super.message,
      {super.operation, super.cause, super.stackTrace})
      : super._(name: 'NotAllowedError');
}

/// The requested device was not found.
class DeviceNotFoundException extends HIDException {
  const DeviceNotFoundException(super.message,
      {super.operation, super.cause, super.stackTrace})
      : super._(name: 'NotFoundError');
}

/// This browser or execution context lacks a required method.
class NotSupportedException extends HIDException {
  const NotSupportedException(super.message,
      {super.operation, super.cause, super.stackTrace})
      : super._(name: 'NotSupportedError');
}

/// The operation is invalid for the current lifecycle state.
class InvalidStateException extends HIDException {
  const InvalidStateException(super.message,
      {super.operation, super.cause, super.stackTrace})
      : super._(name: 'InvalidStateError');
}

/// Opening or communicating with the device failed.
class NetworkException extends HIDException {
  const NetworkException(super.message,
      {super.operation, super.cause, super.stackTrace})
      : super._(name: 'NetworkError');
}

/// The current context, user activation or policy prevented the operation.
class SecurityException extends HIDException {
  const SecurityException(super.message,
      {super.operation, super.cause, super.stackTrace})
      : super._(name: 'SecurityError');
}

/// An in-flight operation was aborted.
class AbortException extends HIDException {
  const AbortException(super.message,
      {super.operation, super.cause, super.stackTrace})
      : super._(name: 'AbortError');
}

/// Convert a rejection only at the JS boundary. Preserve unfamiliar error names.
HIDException browserFailure(Object error, StackTrace stack, String operation,
    {bool device = false, int? reportId}) {
  String? name;
  String? detail;
  try {
    // Promise rejections can also be primitives or ordinary Dart errors.
    final exception = error as JSDOMException;
    name = exception.name;
    detail = exception.message;
  } catch (_) {
    // Missing or non-string properties do not make the original error unusable.
  }
  // A rejection may be a plain JS object without a callable toString.
  // The error handler must always settle the pending Dart operation.
  String fallback() {
    try {
      return error.toString();
    } catch (_) {
      return 'Browser rejected $operation without a readable message.';
    }
  }

  final message = detail ?? fallback();
  if (device) {
    return DeviceException(message,
        name: name,
        operation: operation,
        reportId: reportId,
        cause: error,
        stackTrace: stack);
  }
  return switch (name) {
    'NotAllowedError' => PermissionDeniedException(message,
        operation: operation, cause: error, stackTrace: stack),
    'NotFoundError' => DeviceNotFoundException(message,
        operation: operation, cause: error, stackTrace: stack),
    'NotSupportedError' => NotSupportedException(message,
        operation: operation, cause: error, stackTrace: stack),
    'InvalidStateError' => InvalidStateException(message,
        operation: operation, cause: error, stackTrace: stack),
    'NetworkError' => NetworkException(message,
        operation: operation, cause: error, stackTrace: stack),
    'SecurityError' => SecurityException(message,
        operation: operation, cause: error, stackTrace: stack),
    'AbortError' => AbortException(message,
        operation: operation, cause: error, stackTrace: stack),
    _ => HIDException._(message,
        name: name, operation: operation, cause: error, stackTrace: stack),
  };
}
