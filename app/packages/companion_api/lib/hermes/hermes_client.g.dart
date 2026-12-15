// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'hermes_client.dart';

// dart format off

// **************************************************************************
// RetrofitGenerator
// **************************************************************************

// ignore_for_file: type=lint
// ignore_for_file: unnecessary_brace_in_string_interps,no_leading_underscores_for_local_identifiers,unused_element,unnecessary_string_interpolations,unused_element_parameter,avoid_unused_constructor_parameters,unreachable_from_main,avoid_redundant_argument_values

class _HermesClient extends HermesClient {
  _HermesClient._(this._dio, Dio _transport, {this.baseUrl, this.errorLogger})
    : super._(_transport);

  final Dio _dio;

  String? baseUrl;

  final ParseErrorLogger? errorLogger;

  @override
  Future<Run> hermesCreateRun({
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
    String? idempotencyKey,
    String? xHermesSessionId,
    required RunCreate body,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{
      r'Accept': 'application/json',
      r'Content-Type': 'application/json',
      r'Idempotency-Key': idempotencyKey,
      r'X-Hermes-Session-Id': xHermesSessionId,
    };
    _headers.removeWhere((k, v) => v == null);
    final _data = <String, dynamic>{};
    _data.addAll(body.toJson());
    final _options = _setStreamType<Run>(
      Options(
            method: 'POST',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/bots/${id}/hermes/v1/runs',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late Run _value;
    try {
      _value = Run.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<Run> hermesGetRun({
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
    required String rid,
  }) async {
    final _extra = <String, dynamic>{};
    _extra.addAll(extra);
    final queryParameters = <String, dynamic>{};
    queryParameters.removeWhere((k, v) => v == null);
    final _headers = <String, dynamic>{r'Accept': 'application/json'};
    _headers.removeWhere((k, v) => v == null);
    const Map<String, dynamic>? _data = null;
    final _options = _setStreamType<Run>(
      Options(method: 'GET', headers: _headers, extra: _extra)
          .compose(
            _dio.options,
            '/bots/${id}/hermes/v1/runs/${rid}',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late Run _value;
    try {
      _value = Run.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<HermesAnswerResponse> hermesAnswerRunApproval({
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
    required String rid,
    required HermesAnswerRequest body,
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
    final _options = _setStreamType<HermesAnswerResponse>(
      Options(
            method: 'POST',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/bots/${id}/hermes/v1/runs/${rid}/approval',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late HermesAnswerResponse _value;
    try {
      _value = HermesAnswerResponse.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<HermesAnswerResponse> hermesAnswerRunClarify({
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
    required String rid,
    required HermesAnswerRequest body,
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
    final _options = _setStreamType<HermesAnswerResponse>(
      Options(
            method: 'POST',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/bots/${id}/hermes/v1/runs/${rid}/clarify',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late HermesAnswerResponse _value;
    try {
      _value = HermesAnswerResponse.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<HermesAnswerResponse> hermesAnswerSessionApproval({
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
    required HermesAnswerRequest body,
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
    final _options = _setStreamType<HermesAnswerResponse>(
      Options(
            method: 'POST',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/bots/${id}/hermes/api/sessions/${sid}/approval',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late HermesAnswerResponse _value;
    try {
      _value = HermesAnswerResponse.fromJson(_result.data!);
    } on Object catch (e, s) {
      errorLogger?.logError(e, s, _options, response: _result);
      rethrow;
    }
    return _value;
  }

  @override
  Future<HermesAnswerResponse> hermesAnswerSessionClarify({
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
    required HermesAnswerRequest body,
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
    final _options = _setStreamType<HermesAnswerResponse>(
      Options(
            method: 'POST',
            headers: _headers,
            extra: _extra,
            contentType: 'application/json',
          )
          .compose(
            _dio.options,
            '/bots/${id}/hermes/api/sessions/${sid}/clarify',
            queryParameters: queryParameters,
            data: _data,
            cancelToken: cancelToken,
          )
          .copyWith(baseUrl: _combineBaseUrls(_dio.options.baseUrl, baseUrl)),
    );
    final _result = await _dio.fetch<Map<String, Object?>>(_options);
    late HermesAnswerResponse _value;
    try {
      _value = HermesAnswerResponse.fromJson(_result.data!);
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
