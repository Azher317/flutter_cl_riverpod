import 'package:app/core/errors/failures.dart';
import 'package:app/core/usecase/cancellation.dart';
import 'package:app/core/utils/either.dart';

/// A use case that takes [Params] and returns [T].
///
/// Matches this codebase's existing convention of a single positional
/// param (see `LoginUseCase`), rather than a named `{required Params params}`
/// call — adopted from akwaan_lib's `UseCase` contract but adapted so
/// existing call sites don't need to change.
///
/// [cancelToken] (from `ref.cancelToken()`) is passed down to the data
/// source's `ApiConsumer` call, so leaving the screen stops the request.
abstract class UseCase<T, Params> {
  Future<Either<Failure, T>> call(Params params, {Cancellation? cancelToken});
}

/// A use case that takes no params.
abstract class NoParamsUseCase<T> {
  Future<Either<Failure, T>> call({Cancellation? cancelToken});
}
