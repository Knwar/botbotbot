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
