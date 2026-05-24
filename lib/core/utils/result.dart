/// Lightweight Result type for repository layers.
sealed class Result<T> {
  const Result();

  bool get isSuccess => this is Success<T>;
  bool get isFailure => this is Failure<T>;

  T? get valueOrNull => switch (this) {
        Success(value: final v) => v,
        Failure() => null,
      };

  String? get errorMessage => switch (this) {
        Failure(message: final m) => m,
        Success() => null,
      };

  R when<R>({
    required R Function(T data) success,
    required R Function(String message, Object? error) failure,
  }) =>
      switch (this) {
        Success(value: final v) => success(v),
        Failure(message: final m, error: final e) => failure(m, e),
      };
}

final class Success<T> extends Result<T> {
  const Success(this.value);
  final T value;
}

final class Failure<T> extends Result<T> {
  const Failure(this.message, [this.error]);
  final String message;
  final Object? error;
}
