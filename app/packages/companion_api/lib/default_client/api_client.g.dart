// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'api_client.dart';

// dart format off

// **************************************************************************
// RetrofitGenerator
// **************************************************************************

// ignore_for_file: type=lint
// ignore_for_file: unnecessary_brace_in_string_interps,no_leading_underscores_for_local_identifiers,unused_element,unnecessary_string_interpolations,unused_element_parameter,avoid_unused_constructor_parameters,unreachable_from_main,avoid_redundant_argument_values

class _ApiClient extends ApiClient {
  _ApiClient._(this._dio, Dio _transport, {this.baseUrl, this.errorLogger})
    : super._(_transport);

  final Dio _dio;

  String? baseUrl;

  final ParseErrorLogger? errorLogger;

  @override
  Future<Health> getHealth({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [],
      "openapi.securitySchemes": {},
    },
    CancelToken? cancelToken,
    Options? options,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<Health>(
      Options(method: 'GET', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/healthz',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late Health _value;
    try {
      _value = Health.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<PairResponse> pair({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [],
      "openapi.securitySchemes": {},
    },
    CancelToken? cancelToken,
    Options? options,
    required PairRequest body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<PairResponse>(
      Options(
            method: 'POST',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/pair',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late PairResponse _value;
    try {
      _value = PairResponse.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<void> revokeDevice({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<void>(
      Options(method: 'DELETE', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/devices/${id}',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    await _dio.fetch<void>(_options);
  }

  @override
  Future<RotateResponse> rotateToken({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<RotateResponse>(
      Options(method: 'POST', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/devices/self/rotate',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late RotateResponse _value;
    try {
      _value = RotateResponse.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<ServiceStatus> getHealthStatus({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [],
      "openapi.securitySchemes": {},
    },
    CancelToken? cancelToken,
    Options? options,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<ServiceStatus>(
      Options(method: 'GET', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/health',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late ServiceStatus _value;
    try {
      _value = ServiceStatus.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<Capabilities> getCapabilities({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<Capabilities>(
      Options(method: 'GET', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/capabilities',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late Capabilities _value;
    try {
      _value = Capabilities.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<Bot> createBot({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required BotCreate body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<Bot>(
      Options(
            method: 'POST',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/bots',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late Bot _value;
    try {
      _value = Bot.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<InboxItem> resolveInboxItem({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
    required ResolveRequest body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<InboxItem>(
      Options(
            method: 'POST',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/inbox/${id}/resolve',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late InboxItem _value;
    try {
      _value = InboxItem.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<RetryResponse> retryInboxItem({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<RetryResponse>(
      Options(method: 'POST', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/inbox/${id}/retry',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late RetryResponse _value;
    try {
      _value = RetryResponse.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<void> putPushRegistration({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required PushRegistrationRequest body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<void>(
      Options(
            method: 'PUT',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/push/registration',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    await _dio.fetch<void>(_options);
  }

  @override
  Future<SendTestPushResponse202> sendTestPush({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<SendTestPushResponse202>(
      Options(method: 'POST', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/push/test',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late SendTestPushResponse202 _value;
    try {
      _value = SendTestPushResponse202.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<void> ackPush({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required AckPushRequest body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<void>(
      Options(
            method: 'POST',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/push/ack',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    await _dio.fetch<void>(_options);
  }

  @override
  Future<void> deleteBot({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<void>(
      Options(method: 'DELETE', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/bots/${id}',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    await _dio.fetch<void>(_options);
  }

  @override
  Future<Bot> updateBot({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
    required BotUpdate body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<Bot>(
      Options(
            method: 'PATCH',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/bots/${id}',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late Bot _value;
    try {
      _value = Bot.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<Bot> duplicateBot({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
    required BotDuplicate body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<Bot>(
      Options(
            method: 'POST',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/bots/${id}/duplicate',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late Bot _value;
    try {
      _value = Bot.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<BotSetup> getBotSetup({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<BotSetup>(
      Options(method: 'GET', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/bots/${id}/setup',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late BotSetup _value;
    try {
      _value = BotSetup.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<BotSetup> updateBotSetup({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
    required BotSetupUpdate body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<BotSetup>(
      Options(
            method: 'PATCH',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/bots/${id}/setup',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late BotSetup _value;
    try {
      _value = BotSetup.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<Persona> getBotPersona({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<Persona>(
      Options(method: 'GET', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/bots/${id}/persona',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late Persona _value;
    try {
      _value = Persona.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<Persona> putBotPersona({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
    required Persona body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<Persona>(
      Options(
            method: 'PUT',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/bots/${id}/persona',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late Persona _value;
    try {
      _value = Persona.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<void> updateBotMemory({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
    required MemoryEdit body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<void>(
      Options(
            method: 'PUT',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/bots/${id}/memories',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    await _dio.fetch<void>(_options);
  }

  @override
  Future<void> deleteBotMemory({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
    required String memoryId,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{r'memoryId': memoryId};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<void>(
      Options(method: 'DELETE', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/bots/${id}/memories',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    await _dio.fetch<void>(_options);
  }

  @override
  Future<BotChatRef> openBotChat({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<BotChatRef>(
      Options(method: 'POST', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/bots/${id}/bot-chat',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late BotChatRef _value;
    try {
      _value = BotChatRef.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<ArchivedSessions> listArchivedSessions({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<ArchivedSessions>(
      Options(method: 'GET', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/bots/${id}/sessions/archived',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late ArchivedSessions _value;
    try {
      _value = ArchivedSessions.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<OtherSessions> listOtherSessions({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
    int? limit,
    int? offset,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{
      r'limit': limit,
      r'offset': offset,
    };
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<OtherSessions>(
      Options(method: 'GET', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/bots/${id}/sessions/other',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late OtherSessions _value;
    try {
      _value = OtherSessions.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<ChatSettings> getChatSettings({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
    required String sid,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<ChatSettings>(
      Options(method: 'GET', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/bots/${id}/sessions/${sid}/settings',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late ChatSettings _value;
    try {
      _value = ChatSettings.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<ChatSettings> putChatSettings({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
    required String sid,
    required ChatSettingsUpdate body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<ChatSettings>(
      Options(
            method: 'PUT',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/bots/${id}/sessions/${sid}/settings',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late ChatSettings _value;
    try {
      _value = ChatSettings.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<UploadedFile> uploadBotFile({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
    required FileUpload body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<UploadedFile>(
      Options(
            method: 'POST',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/bots/${id}/files',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late UploadedFile _value;
    try {
      _value = UploadedFile.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<BotVoice> getBotVoice({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<BotVoice>(
      Options(method: 'GET', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/bots/${id}/voice',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late BotVoice _value;
    try {
      _value = BotVoice.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<Transcript> transcribeBotVoice({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
    required VoiceClip body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<Transcript>(
      Options(
            method: 'POST',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/bots/${id}/voice/transcribe',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late Transcript _value;
    try {
      _value = Transcript.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<SpokenAudio> speakBotVoice({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
    required SpeakRequest body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<SpokenAudio>(
      Options(
            method: 'POST',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/bots/${id}/voice/speak',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late SpokenAudio _value;
    try {
      _value = SpokenAudio.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<BotAppearance> getBotAppearance({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<BotAppearance>(
      Options(method: 'GET', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/bots/${id}/appearance',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late BotAppearance _value;
    try {
      _value = BotAppearance.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<BotAppearance> putBotAppearance({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
    required BotAppearanceUpdate body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<BotAppearance>(
      Options(
            method: 'PUT',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/bots/${id}/appearance',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late BotAppearance _value;
    try {
      _value = BotAppearance.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<BotAppearance> putChatBackground({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
    required String sid,
    required ChatBackground body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<BotAppearance>(
      Options(
            method: 'PUT',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/bots/${id}/appearance/chats/${sid}',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late BotAppearance _value;
    try {
      _value = BotAppearance.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<BotAppearance> deleteChatBackground({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
    required String sid,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<BotAppearance>(
      Options(method: 'DELETE', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/bots/${id}/appearance/chats/${sid}',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late BotAppearance _value;
    try {
      _value = BotAppearance.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<Messaging> getBotMessaging({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<Messaging>(
      Options(method: 'GET', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/bots/${id}/messaging',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late Messaging _value;
    try {
      _value = Messaging.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<MessagingInstall> installMessagingPlatform({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
    required String name,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<MessagingInstall>(
      Options(method: 'POST', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/bots/${id}/messaging/catalog/${name}/install',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late MessagingInstall _value;
    try {
      _value = MessagingInstall.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<TelegramSetup> startTelegramSetup({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
    required TelegramSetupStart body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<TelegramSetup>(
      Options(
            method: 'POST',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/bots/${id}/messaging/telegram/setup',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late TelegramSetup _value;
    try {
      _value = TelegramSetup.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<TelegramSetupStatus> getTelegramSetup({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
    required String setupId,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<TelegramSetupStatus>(
      Options(method: 'GET', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/bots/${id}/messaging/telegram/setup/${setupId}',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late TelegramSetupStatus _value;
    try {
      _value = TelegramSetupStatus.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<void> cancelTelegramSetup({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
    required String setupId,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<void>(
      Options(method: 'DELETE', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/bots/${id}/messaging/telegram/setup/${setupId}',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    await _dio.fetch<void>(_options);
  }

  @override
  Future<MessagingApplied> applyTelegramSetup({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
    required String setupId,
    required TelegramSetupApply body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<MessagingApplied>(
      Options(
            method: 'POST',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/bots/${id}/messaging/telegram/setup/${setupId}/apply',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late MessagingApplied _value;
    try {
      _value = MessagingApplied.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<WhatsAppSetup> startWhatsAppSetup({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
    required WhatsAppSetupStart body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<WhatsAppSetup>(
      Options(
            method: 'POST',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/bots/${id}/messaging/whatsapp/setup',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late WhatsAppSetup _value;
    try {
      _value = WhatsAppSetup.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<WhatsAppSetup> getWhatsAppSetup({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
    required String setupId,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<WhatsAppSetup>(
      Options(method: 'GET', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/bots/${id}/messaging/whatsapp/setup/${setupId}',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late WhatsAppSetup _value;
    try {
      _value = WhatsAppSetup.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<void> cancelWhatsAppSetup({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
    required String setupId,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<void>(
      Options(method: 'DELETE', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/bots/${id}/messaging/whatsapp/setup/${setupId}',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    await _dio.fetch<void>(_options);
  }

  @override
  Future<MessagingApplied> applyWhatsAppSetup({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
    required String setupId,
    required WhatsAppSetupApply body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<MessagingApplied>(
      Options(
            method: 'POST',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/bots/${id}/messaging/whatsapp/setup/${setupId}/apply',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late MessagingApplied _value;
    try {
      _value = MessagingApplied.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<BotAccess> getBotAccess({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<BotAccess>(
      Options(method: 'GET', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/bots/${id}/messaging/access',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late BotAccess _value;
    try {
      _value = BotAccess.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<void> approvePairing({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
    required PairingAnswer body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<void>(
      Options(
            method: 'POST',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/bots/${id}/messaging/access/approve',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    await _dio.fetch<void>(_options);
  }

  @override
  Future<void> denyPairing({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
    required PairingAnswer body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<void>(
      Options(
            method: 'POST',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/bots/${id}/messaging/access/deny',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    await _dio.fetch<void>(_options);
  }

  @override
  Future<void> revokePairing({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
    required PairingRevoke body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<void>(
      Options(
            method: 'POST',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/bots/${id}/messaging/access/revoke',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    await _dio.fetch<void>(_options);
  }

  @override
  Future<MessagingSaved> updateMessagingPlatform({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
    required String platform,
    required MessagingPlatformUpdate body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<MessagingSaved>(
      Options(
            method: 'PUT',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/bots/${id}/messaging/${platform}',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late MessagingSaved _value;
    try {
      _value = MessagingSaved.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<MessagingSaved> removeMessagingPlatform({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
    required String platform,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<MessagingSaved>(
      Options(method: 'DELETE', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/bots/${id}/messaging/${platform}',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late MessagingSaved _value;
    try {
      _value = MessagingSaved.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<MessagingTest> testMessagingPlatform({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
    required String platform,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<MessagingTest>(
      Options(method: 'POST', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/bots/${id}/messaging/${platform}/test',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late MessagingTest _value;
    try {
      _value = MessagingTest.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<Task> createTask({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
    required TaskCreate body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<Task>(
      Options(
            method: 'POST',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/bots/${id}/tasks',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late Task _value;
    try {
      _value = Task.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<Task> getTask({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
    required String jid,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<Task>(
      Options(method: 'GET', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/bots/${id}/tasks/${jid}',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late Task _value;
    try {
      _value = Task.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<void> deleteTask({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
    required String jid,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<void>(
      Options(method: 'DELETE', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/bots/${id}/tasks/${jid}',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    await _dio.fetch<void>(_options);
  }

  @override
  Future<Task> updateTask({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
    required String jid,
    required TaskUpdate body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<Task>(
      Options(
            method: 'PATCH',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/bots/${id}/tasks/${jid}',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late Task _value;
    try {
      _value = Task.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<Task> runTask({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
    required String jid,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<Task>(
      Options(method: 'POST', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/bots/${id}/tasks/${jid}/run',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late Task _value;
    try {
      _value = Task.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<TaskStop> stopTask({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
    required String jid,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<TaskStop>(
      Options(method: 'POST', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/bots/${id}/tasks/${jid}/stop',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late TaskStop _value;
    try {
      _value = TaskStop.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<Activity> getActivity({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<Activity>(
      Options(method: 'GET', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/activity',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late Activity _value;
    try {
      _value = Activity.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<Machine> getMachine({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<Machine>(
      Options(method: 'GET', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/machine',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late Machine _value;
    try {
      _value = Machine.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<Accepted> restartGateway({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<Accepted>(
      Options(method: 'POST', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/machine/gateway/restart',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late Accepted _value;
    try {
      _value = Accepted.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<Scheduler> setScheduler({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required SchedulerUpdate body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<Scheduler>(
      Options(
            method: 'PUT',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/machine/scheduler',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late Scheduler _value;
    try {
      _value = Scheduler.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<HealthCheck> runHealthCheck({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<HealthCheck>(
      Options(method: 'POST', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/machine/health-check',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late HealthCheck _value;
    try {
      _value = HealthCheck.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<Models> getModels({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<Models>(
      Options(method: 'GET', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/models',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late Models _value;
    try {
      _value = Models.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<Models> setDefaultModel({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required ModelChoice body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<Models>(
      Options(
            method: 'PUT',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/models/default',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late Models _value;
    try {
      _value = Models.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<Models> setScheduledModel({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required ScheduledModel body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<Models>(
      Options(
            method: 'PUT',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/models/scheduled',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late Models _value;
    try {
      _value = Models.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<ModelEndpoint> saveModelEndpoint({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required ModelEndpointSave body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<ModelEndpoint>(
      Options(
            method: 'POST',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/models/endpoints',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late ModelEndpoint _value;
    try {
      _value = ModelEndpoint.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<ModelEndpointTestResult> testModelEndpoint({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required ModelEndpointTest body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<ModelEndpointTestResult>(
      Options(
            method: 'POST',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/models/endpoints/test',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late ModelEndpointTestResult _value;
    try {
      _value = ModelEndpointTestResult.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<void> deleteModelEndpoint({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String endpointId,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<void>(
      Options(method: 'DELETE', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/models/endpoints/${endpointId}',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    await _dio.fetch<void>(_options);
  }

  @override
  Future<KeySet> setKey({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String name,
    required KeyValue body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<KeySet>(
      Options(
            method: 'PUT',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/keys/${name}',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late KeySet _value;
    try {
      _value = KeySet.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<void> deleteKey({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String name,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<void>(
      Options(method: 'DELETE', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/keys/${name}',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    await _dio.fetch<void>(_options);
  }

  @override
  Future<void> setSkill({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String name,
    required CapabilityToggle body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<void>(
      Options(
            method: 'PUT',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/skills/${name}',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    await _dio.fetch<void>(_options);
  }

  @override
  Future<HubInstallStarted> installHubSkill({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required HubInstall body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<HubInstallStarted>(
      Options(
            method: 'POST',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/skills-hub/install',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late HubInstallStarted _value;
    try {
      _value = HubInstallStarted.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<RestartRequired> setPlugin({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String name,
    required CapabilityToggle body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<RestartRequired>(
      Options(
            method: 'PUT',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/plugins/${name}',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late RestartRequired _value;
    try {
      _value = RestartRequired.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<RestartRequired> removePlugin({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String name,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<RestartRequired>(
      Options(method: 'DELETE', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/plugins/${name}',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late RestartRequired _value;
    try {
      _value = RestartRequired.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<McpServerAdded> addMcpServer({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required McpServerCreate body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<McpServerAdded>(
      Options(
            method: 'POST',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/mcp-servers',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late McpServerAdded _value;
    try {
      _value = McpServerAdded.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<RestartRequired> setMcpServer({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String name,
    required CapabilityToggle body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<RestartRequired>(
      Options(
            method: 'PUT',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/mcp-servers/${name}',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late RestartRequired _value;
    try {
      _value = RestartRequired.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<RestartRequired> removeMcpServer({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String name,
    String? bot,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{r'bot': bot};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<RestartRequired>(
      Options(method: 'DELETE', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/mcp-servers/${name}',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late RestartRequired _value;
    try {
      _value = RestartRequired.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<McpTest> testMcpServer({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String name,
    String? bot,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{r'bot': bot};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<McpTest>(
      Options(method: 'POST', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/mcp-servers/${name}/test',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late McpTest _value;
    try {
      _value = McpTest.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<HermesConnection> getHermesConnection({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<HermesConnection>(
      Options(method: 'GET', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/hermes/connection',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late HermesConnection _value;
    try {
      _value = HermesConnection.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<HermesConnection> setHermesToken({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required SetHermesTokenRequest body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<HermesConnection>(
      Options(
            method: 'PUT',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/hermes/connection/token',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late HermesConnection _value;
    try {
      _value = HermesConnection.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<HermesConnection> signInToHermes({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required SignInToHermesRequest body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<HermesConnection>(
      Options(
            method: 'POST',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/hermes/connection/sign-in',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late HermesConnection _value;
    try {
      _value = HermesConnection.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<void> signOutOfHermes({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<void>(
      Options(method: 'DELETE', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/hermes/connection/sign-in',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    await _dio.fetch<void>(_options);
  }

  @override
  Future<StartHermesBrowserSignInResponse200> startHermesBrowserSignIn({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required StartHermesBrowserSignInRequest body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<StartHermesBrowserSignInResponse200>(
      Options(
            method: 'POST',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/hermes/connection/sign-in/browser',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late StartHermesBrowserSignInResponse200 _value;
    try {
      _value = StartHermesBrowserSignInResponse200.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<HermesConnection> completeHermesBrowserSignIn({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required CompleteHermesBrowserSignInRequest body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<HermesConnection>(
      Options(
            method: 'POST',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/hermes/connection/sign-in/browser/complete',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late HermesConnection _value;
    try {
      _value = HermesConnection.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<RestartRequired> setMcpServerTools({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String name,
    required McpToolFilter body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<RestartRequired>(
      Options(
            method: 'PUT',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/mcp-servers/${name}/tools',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late RestartRequired _value;
    try {
      _value = RestartRequired.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<McpSignIn> startMcpSignIn({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String name,
    required StartMcpSignInRequest body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<McpSignIn>(
      Options(
            method: 'POST',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/mcp-servers/${name}/sign-in',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late McpSignIn _value;
    try {
      _value = McpSignIn.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<McpSignIn> getMcpSignIn({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String name,
    required String flowId,
    String? bot,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{r'bot': bot};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<McpSignIn>(
      Options(method: 'GET', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/mcp-servers/${name}/sign-in/${flowId}',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late McpSignIn _value;
    try {
      _value = McpSignIn.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<void> cancelMcpSignIn({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String name,
    required String flowId,
    String? bot,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{r'bot': bot};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<void>(
      Options(method: 'DELETE', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/mcp-servers/${name}/sign-in/${flowId}',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    await _dio.fetch<void>(_options);
  }

  @override
  Future<PluginCatalog> getPluginCatalog({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    String? q,
    String? category,
    int? limit,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{
      r'q': q,
      r'category': category,
      r'limit': limit,
    };
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<PluginCatalog>(
      Options(method: 'GET', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/plugins/catalog',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late PluginCatalog _value;
    try {
      _value = PluginCatalog.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<PluginInstalled> installPlugin({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required InstallPluginRequest body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<PluginInstalled>(
      Options(
            method: 'POST',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/plugins/install',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late PluginInstalled _value;
    try {
      _value = PluginInstalled.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<PluginsUpdated> updateAllPlugins({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<PluginsUpdated>(
      Options(method: 'POST', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/plugins/update-all',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late PluginsUpdated _value;
    try {
      _value = PluginsUpdated.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<PluginUpdated> updatePlugin({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String name,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<PluginUpdated>(
      Options(method: 'POST', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/plugins/${name}/update',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late PluginUpdated _value;
    try {
      _value = PluginUpdated.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<ToolsetDetail> getBotTool({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
    required String toolset,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<ToolsetDetail>(
      Options(method: 'GET', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/bots/${id}/tools/${toolset}',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late ToolsetDetail _value;
    try {
      _value = ToolsetDetail.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<ToolsetSwitched> setBotToolEnabled({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
    required String toolset,
    required SetBotToolEnabledRequest body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<ToolsetSwitched>(
      Options(
            method: 'PUT',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/bots/${id}/tools/${toolset}',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late ToolsetSwitched _value;
    try {
      _value = ToolsetSwitched.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<ToolsetProviderSet> setBotToolProvider({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
    required String toolset,
    required SetBotToolProviderRequest body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<ToolsetProviderSet>(
      Options(
            method: 'PUT',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/bots/${id}/tools/${toolset}/provider',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late ToolsetProviderSet _value;
    try {
      _value = ToolsetProviderSet.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<ToolsetKeys> setBotToolKeys({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
    required String toolset,
    required SetBotToolKeysRequest body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<ToolsetKeys>(
      Options(
            method: 'PUT',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/bots/${id}/tools/${toolset}/keys',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late ToolsetKeys _value;
    try {
      _value = ToolsetKeys.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<void> setBotToolModel({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
    required String toolset,
    required SetBotToolModelRequest body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<void>(
      Options(
            method: 'PUT',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/bots/${id}/tools/${toolset}/model',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    await _dio.fetch<void>(_options);
  }

  @override
  Future<ToolsetSetup> getBotToolSetup({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
    required String toolset,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<ToolsetSetup>(
      Options(method: 'GET', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/bots/${id}/tools/${toolset}/setup',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late ToolsetSetup _value;
    try {
      _value = ToolsetSetup.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<ToolsetSetup> startBotToolSetup({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
    required String toolset,
    required StartBotToolSetupRequest body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<ToolsetSetup>(
      Options(
            method: 'POST',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/bots/${id}/tools/${toolset}/setup',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late ToolsetSetup _value;
    try {
      _value = ToolsetSetup.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<MemoryProviders> listMemoryProviders({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<MemoryProviders>(
      Options(method: 'GET', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/bots/${id}/memory-providers',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late MemoryProviders _value;
    try {
      _value = MemoryProviders.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<MemoryProviderActive> setMemoryProvider({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
    required SetMemoryProviderRequest body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<MemoryProviderActive>(
      Options(
            method: 'PUT',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/bots/${id}/memory-provider',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late MemoryProviderActive _value;
    try {
      _value = MemoryProviderActive.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<MemoryProviderConfig> getMemoryProvider({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
    required String name,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<MemoryProviderConfig>(
      Options(method: 'GET', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/bots/${id}/memory-providers/${name}',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late MemoryProviderConfig _value;
    try {
      _value = MemoryProviderConfig.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<MemoryProviderActive> saveMemoryProvider({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
    required String name,
    required MemoryProviderValues body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<MemoryProviderActive>(
      Options(
            method: 'PUT',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/bots/${id}/memory-providers/${name}',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late MemoryProviderActive _value;
    try {
      _value = MemoryProviderActive.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<MemoryProviderSetup> setupMemoryProvider({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
    required String name,
    required SetupMemoryProviderRequest body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<MemoryProviderSetup>(
      Options(
            method: 'POST',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/bots/${id}/memory-providers/${name}/setup',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late MemoryProviderSetup _value;
    try {
      _value = MemoryProviderSetup.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<ModelRouting> getModelRouting({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    String? bot,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{r'bot': bot};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<ModelRouting>(
      Options(method: 'GET', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/models/routing',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late ModelRouting _value;
    try {
      _value = ModelRouting.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<RestartRequired> setModelRouting({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required ProviderRoutingUpdate body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<RestartRequired>(
      Options(
            method: 'PUT',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/models/routing',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late RestartRequired _value;
    try {
      _value = RestartRequired.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<RestartRequired> setModelFallbacks({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required FallbacksUpdate body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<RestartRequired>(
      Options(
            method: 'PUT',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/models/fallbacks',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late RestartRequired _value;
    try {
      _value = RestartRequired.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<ConfigFile> getConfigFile({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    String? bot,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{r'bot': bot};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<ConfigFile>(
      Options(method: 'GET', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/config-file',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late ConfigFile _value;
    try {
      _value = ConfigFile.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<ConfigFileSaved> putConfigFile({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required ConfigFileSave body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<ConfigFileSaved>(
      Options(
            method: 'PUT',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/config-file',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late ConfigFileSaved _value;
    try {
      _value = ConfigFileSaved.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<ConfigRevision> getConfigRevision({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required int rid,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<ConfigRevision>(
      Options(method: 'GET', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/config-file/revisions/${rid}',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late ConfigRevision _value;
    try {
      _value = ConfigRevision.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<Room> createRoom({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required RoomCreate body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<Room>(
      Options(
            method: 'POST',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/rooms',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late Room _value;
    try {
      _value = Room.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<void> deleteRoom({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String rid,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<void>(
      Options(method: 'DELETE', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/rooms/${rid}',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    await _dio.fetch<void>(_options);
  }

  @override
  Future<RoomMessages> listRoomMessages({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String rid,
    int? since,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{r'since': since};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<RoomMessages>(
      Options(method: 'GET', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/rooms/${rid}/messages',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late RoomMessages _value;
    try {
      _value = RoomMessages.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<RoomMessage> sendRoomMessage({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String rid,
    required RoomSend body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<RoomMessage>(
      Options(
            method: 'POST',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/rooms/${rid}/messages',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late RoomMessage _value;
    try {
      _value = RoomMessage.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<void> deleteLibraryFile({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String id,
    required String path,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{r'path': path};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<void>(
      Options(method: 'DELETE', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/bots/${id}/library',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    await _dio.fetch<void>(_options);
  }

  @override
  Future<Webhooks> getWebhooks({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<Webhooks>(
      Options(method: 'GET', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/webhooks',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late Webhooks _value;
    try {
      _value = Webhooks.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<WebhookCreated> createWebhook({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required WebhookCreate body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<WebhookCreated>(
      Options(
            method: 'POST',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/webhooks',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late WebhookCreated _value;
    try {
      _value = WebhookCreated.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<WebhooksEnabled> enableWebhooks({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<WebhooksEnabled>(
      Options(method: 'POST', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/webhooks/enable',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late WebhooksEnabled _value;
    try {
      _value = WebhooksEnabled.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<void> deleteWebhook({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String name,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<void>(
      Options(method: 'DELETE', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/webhooks/${name}',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    await _dio.fetch<void>(_options);
  }

  @override
  Future<SetWebhookEnabledResponse200> setWebhookEnabled({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    required String name,
    required SetWebhookEnabledRequest body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<SetWebhookEnabledResponse200>(
      Options(
            method: 'PUT',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/webhooks/${name}/enabled',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late SetWebhookEnabledResponse200 _value;
    try {
      _value = SetWebhookEnabledResponse200.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<Usage> getUsage({
    Map<String, Object?> extra = const {
      "openapi.servers": [
        {"url": "/"},
      ],
      "openapi.security": [
        {"deviceToken": []},
      ],
      "openapi.securitySchemes": {
        "deviceToken": {
          "type": "http",
          "scheme": "bearer",
          "bearerFormat": "bbb_<43 chars base64url>",
          "description": "A device token from POST /pair. Errors: 401 `unauthorized` (missing, malformed or unknown token), 401 `device_revoked`, 403 `insufficient_scope`, 429 `rate_limited` (300 requests a minute per device).\n",
        },
      },
    },
    CancelToken? cancelToken,
    Options? options,
    int? days,
    String? bot,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{r'days': days, r'bot': bot};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<Usage>(
      Options(method: 'GET', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/usage',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late Usage _value;
    try {
      _value = Usage.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  RequestOptions _setStreamType<T>(RequestOptions requestOptions) {
    if (T != dynamic &&
        !(requestOptions.responseType == ResponseType.bytes ||
            requestOptions.responseType == ResponseType.stream)) {
      if (T == String) {
        requestOptions.responseType = ResponseType.plain;
      } else {
        requestOptions.responseType = ResponseType.json;
      }
    }
    return requestOptions;
  }

  String _combineBaseUrls(String dioBaseUrl, String? baseUrl) {
    if (baseUrl == null || baseUrl.trim().isEmpty) {
      return dioBaseUrl;
    }

    final url = Uri.parse(baseUrl);

    if (url.isAbsolute) {
      return url.toString();
    }

    return Uri.parse(dioBaseUrl).resolveUri(url).toString();
  }
}

// dart format on
