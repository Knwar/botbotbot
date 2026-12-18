import 'package:companion_api/companion_api.dart' as api;
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/failure.dart';
import 'companion_gateway.dart';
import 'dio_companion_gateway.dart' show remoteErrorOf;
import 'providers.dart';

/// The generated client for the management routes (contract 1.1: bots,
/// tasks, activity, machine, models, keys, capabilities, config, rooms).
/// Screens call it through [manage], which turns every failure into a
/// [RemoteError].
final apiClientProvider = Provider<api.ApiClient>(
  (ref) => api.CompanionApi(ref.watch(companionDioProvider)).api,
);

/// The problem code a server without Hermes management answers with
/// (HERMES_DASHBOARD_TOKEN unset on the machine).
const managementNotSetUp = 'dashboard_not_configured';

/// Runs a management call. Failures become [RemoteError]s; a refusal keeps
/// the problem's `code` and `detail` ([RejectedError]), so screens can say
/// what was wrong.
Future<T> manage<T>(Future<T> Function() call) async {
  try {
    return await call();
  } on DioException catch (e) {
    throw _problemOf(e);
  } on Failure catch (f) {
    throw remoteErrorOf(f);
  }
}

RemoteError _problemOf(DioException e) {
  final data = e.response?.data;
  final status = e.response?.statusCode;
  if (data is Map) {
    final code = data['code'];
    final detail = data['detail'];
    // Management has its own refusals the generic mapping would call "busy"
    // or "try again": not set up, Hermes unreachable or refusing.
    if (code is String &&
        (status == null || status < 500 || code == managementNotSetUp)) {
      if (status != 401) {
        return RejectedError(
          code,
          status: status,
          detail: detail is String ? detail : null,
        );
      }
    }
  }
  return remoteErrorOf(e);
}

/// Whether [error] means the machine has management turned off.
bool isManagementNotSetUp(Object? error) =>
    error is RejectedError && error.code == managementNotSetUp;
