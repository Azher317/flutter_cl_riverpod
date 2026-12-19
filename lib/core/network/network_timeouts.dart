/// How long a request may take before it ends as a `TimeoutFailure`.
///
/// The defaults are set on the app's Dio (`appDioOptions`, dio_module.dart).
/// An upload marks its call with [upload], which gives it [uploadSend] to
/// send its body instead of [send].
abstract final class NetworkTimeouts {
  /// Opening the connection.
  static const connect = Duration(seconds: 15);

  /// Sending the request body.
  static const send = Duration(seconds: 30);

  /// Waiting for, and reading, the answer.
  static const receive = Duration(seconds: 30);

  /// Sending an upload's body (photos, files).
  static const uploadSend = Duration(seconds: 120);

  static const _uploadKey = 'upload';

  /// The `extra` for an upload call (a multipart `FormData` body), with any
  /// other [extra] kept: `api.post(path, data: form, extra: NetworkTimeouts.upload())`.
  static Map<String, dynamic> upload([Map<String, dynamic>? extra]) => {
    ...?extra,
    _uploadKey: true,
  };

  /// The send limit for a call with this [extra]: [uploadSend] for an upload,
  /// else `null` (the Dio default, [send]).
  static Duration? sendFor(Map<String, dynamic>? extra) =>
      extra?[_uploadKey] == true ? uploadSend : null;
}
