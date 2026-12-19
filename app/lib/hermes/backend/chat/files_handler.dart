import 'dart:convert';

import 'package:dio/dio.dart';

import '../../rest/hermes_rest.dart';
import '../hermes_backend.dart';
import 'chat_common.dart';

// Files in a chat: ones a bot names in a reply (`MEDIA:/path`), read with
// Hermes's file API (`/api/files/download`, which keeps Hermes's own
// sensitive-path guard), and ones the user attaches, staged with Hermes's
// chat upload (`/api/chat/file-upload`, kept seven days).

/// Files over this stay on the machine.
const mediaMaxBytes = 25 * 1024 * 1024;

/// Hermes's own cap on an attachment.
const uploadMaxBytes = 16 * 1024 * 1024;

const _types = {
  '.png': 'image/png',
  '.jpg': 'image/jpeg',
  '.jpeg': 'image/jpeg',
  '.gif': 'image/gif',
  '.webp': 'image/webp',
  '.bmp': 'image/bmp',
  '.svg': 'image/svg+xml',
  '.pdf': 'application/pdf',
  '.txt': 'text/plain; charset=utf-8',
  '.md': 'text/markdown; charset=utf-8',
  '.csv': 'text/csv; charset=utf-8',
  '.json': 'application/json',
  '.html': 'text/plain; charset=utf-8',
  '.mp3': 'audio/mpeg',
  '.m4a': 'audio/mp4',
  '.ogg': 'audio/ogg',
  '.wav': 'audio/wav',
  '.mp4': 'video/mp4',
  '.webm': 'video/webm',
  '.zip': 'application/zip',
};

/// A file's content type, by its extension.
String mediaType(String path) {
  final name = path.split('/').last;
  final dot = name.lastIndexOf('.');
  return dot < 0
      ? 'application/octet-stream'
      : _types[name.substring(dot).toLowerCase()] ?? 'application/octet-stream';
}

/// Files that hold keys or private state: never served.
final secretName = RegExp(
  r'^(\.env.*|auth.*\.json|.*\.(pem|key|p12|db|db-wal|db-shm|sqlite3?)'
  r'|id_(rsa|ed25519|ecdsa).*|config\.ya?ml|.*\.token)$',
  caseSensitive: false,
);

/// Folders that hold keys, whatever Hermes's own guard says.
final privateDir = RegExp(
  r'^\.(ssh|gnupg|aws|azure|kube|docker|git|config/gcloud|password-store)$',
  caseSensitive: false,
);

const _notFound = HermesProblem(
  404,
  'media_not_found',
  'This file is not available from the machine',
);

const _tooLarge = HermesProblem(
  413,
  'media_too_large',
  'Files over 25 MB stay on the machine',
);

/// `GET /bots/{id}/media?path=`: a file a bot named, as bytes.
Future<HermesResponse> getBotMedia(HermesContext ctx, HermesRequest req) async {
  final bot = await requireChatBot(ctx, req);
  final path = req.queryParam('path') ?? '';
  final parts = path.split('/');
  if (!path.startsWith('/') ||
      path.contains('\u0000') ||
      parts.any((p) => p == '..' || privateDir.hasMatch(p)) ||
      secretName.hasMatch(parts.last)) {
    throw _notFound;
  }
  final Response<List<int>> res;
  try {
    res = await ctx.rest.dio.get<List<int>>(
      '/api/files/download',
      queryParameters: {'path': path, 'profile': bot},
      options: Options(
        responseType: ResponseType.bytes,
        receiveTimeout: const Duration(minutes: 2),
      ),
    );
  } on DioException catch (e) {
    final status = e.response?.statusCode;
    if (status == 413) throw _tooLarge;
    if (status != null && status != 401) throw _notFound;
    throw HermesRest.errorOf(e, ctx.now());
  }
  final length = int.tryParse(res.headers.value('content-length') ?? '');
  final bytes = res.data ?? const <int>[];
  if ((length ?? 0) > mediaMaxBytes || bytes.length > mediaMaxBytes) {
    throw _tooLarge;
  }
  return HermesResponse.bytes(bytes, contentType: mediaType(path));
}

final _base64 = RegExp(r'^[A-Za-z0-9+/]*={0,2}$');

/// Strict base64, or 400 `invalid_base64`.
List<int> decodeBase64(Object? data, String what) {
  final clean = data is String ? data.replaceAll(RegExp(r'\s+'), '') : '';
  if (data is! String || clean.length % 4 != 0 || !_base64.hasMatch(clean)) {
    throw HermesProblem(400, 'invalid_base64', '$what is not valid base64');
  }
  return base64Decode(clean);
}

/// `POST /bots/{id}/files` `{name, data}`: puts a file on the machine for
/// the bot to open. 201 with its path there.
Future<HermesResponse> uploadBotFile(
  HermesContext ctx,
  HermesRequest req,
) async {
  final bot = await requireChatBot(ctx, req);
  final body = req.jsonBody;
  final bytes = decodeBase64(body['data'], 'the file');
  if (bytes.isEmpty) {
    throw const HermesProblem(400, 'file_empty', 'the file is empty');
  }
  if (bytes.length > uploadMaxBytes) {
    throw const HermesProblem(
      413,
      'file_too_large',
      'Files over 16 MB cannot be sent to the bot',
    );
  }
  final raw = body['name'] is String ? body['name']! as String : '';
  final cleaned = raw.replaceAll(RegExp(r'[/\\\u0000]'), '_').trim();
  final name = cleaned.isEmpty ? 'attachment' : cleaned;
  final Response<Object?> res;
  try {
    res = await ctx.rest.dio.post<Object?>(
      '/api/chat/file-upload',
      queryParameters: {'profile': bot},
      data: FormData.fromMap({
        'file': MultipartFile.fromBytes(bytes, filename: name),
      }),
      options: Options(
        sendTimeout: const Duration(minutes: 2),
        receiveTimeout: const Duration(minutes: 2),
      ),
    );
  } on DioException catch (e) {
    if (e.response?.statusCode == 413) {
      throw const HermesProblem(
        413,
        'file_too_large',
        'Files over 16 MB cannot be sent to the bot',
      );
    }
    throw HermesRest.errorOf(e, ctx.now());
  }
  final r = jsonMap(res.data);
  final path = nonEmpty(r['path']);
  if (path == null) {
    throw const HermesProblem(
      502,
      'hermes_bad_response',
      'Hermes did not say where it put the file',
    );
  }
  return HermesResponse.json({
    'path': path,
    'name': name,
    'size': r['size'] is int ? r['size'] : bytes.length,
  }, status: 201);
}
