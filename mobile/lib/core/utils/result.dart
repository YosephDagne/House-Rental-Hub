/// Generic Result type to handle Success and Failure without unhandled crashes
class Result<T> {
  final T? data;
  final String? error;
  final int? statusCode;
  final bool isSuccess;

  Result.success(this.data)
      : error = null,
        statusCode = 200,
        isSuccess = true;

  Result.failure(this.error, {this.statusCode})
      : data = null,
        isSuccess = false;

  bool get isFailure => !isSuccess;
}
