import 'package:botbotbot/app/bootstrap.dart';
import 'package:botbotbot/data/remote/companion_gateway.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('retries only failures that can pass on their own, three times', () {
    expect(
      retryPolicy(0, const TransientError()),
      const Duration(milliseconds: 500),
    );
    expect(retryPolicy(2, const TransientError()), const Duration(seconds: 2));
    expect(retryPolicy(3, const TransientError()), isNull);
    expect(
      retryPolicy(0, const BusyError(Duration(seconds: 7))),
      const Duration(seconds: 7),
    );
    expect(retryPolicy(0, const OfflineError()), isNull);
    expect(retryPolicy(0, const AuthError()), isNull);
    expect(
      retryPolicy(
        0,
        const RejectedError('dashboard_not_configured', status: 503),
      ),
      isNull,
    );
    expect(retryPolicy(0, StateError('bug')), isNull);
  });
}
