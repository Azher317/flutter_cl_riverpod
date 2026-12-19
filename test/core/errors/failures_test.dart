// Rule: Failure.isTransient tells the retry policy which failures may pass
// if the same call is tried again (lib/core/errors/failures.dart), and
// isSilent marks the one kind never shown.
import 'package:app/core/errors/failures.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // kind -> (isTransient, isSilent)
  final table = <Failure, (bool, bool)>{
    const NetworkFailure(''): (true, false),
    const TimeoutFailure(): (true, false),
    const ServerFailure(''): (true, false),
    const RateLimitedFailure(): (true, false),
    const MaintenanceFailure(): (false, false),
    const UnknownFailure(): (false, false),
    const BadRequestFailure(''): (false, false),
    const UnauthorizedFailure(''): (false, false),
    const ForbiddenFailure(''): (false, false),
    const NotFoundFailure(''): (false, false),
    const ConflictFailure(''): (false, false),
    const ValidationFailure(''): (false, false),
    const UpdateRequiredFailure(): (false, false),
    const InvalidCredentialsFailure(''): (false, false),
    const CacheFailure(''): (false, false),
    const CancelledFailure(): (false, true),
  };

  for (final MapEntry(key: failure, value: (transient, silent))
      in table.entries) {
    test(
      '${failure.runtimeType}: isTransient $transient, isSilent $silent',
      () {
        expect(failure.isTransient, transient);
        expect(failure.isSilent, silent);
      },
    );
  }
}
