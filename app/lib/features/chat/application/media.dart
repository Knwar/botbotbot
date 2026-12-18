import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart' as ap;
import 'package:companion_api/companion_api.dart' as api;
import 'package:file_picker/file_picker.dart' as fp;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart' as ip;
import 'package:record/record.dart' as rec;

import '../../../data/attachments/attachment.dart';
import '../../../data/remote/companion_gateway.dart' show RemoteError;
import '../../../data/remote/management.dart';

/// A file the user picked: where the picker left it, and its name.
typedef PickedFile = ({String path, String name});

/// The photo library, the camera and the file browser. Tests swap it.
abstract interface class MediaPicker {
  /// Photos from the library (several at once); empty when cancelled.
  Future<List<PickedFile>> photos();

  /// A photo taken now; null when cancelled.
  Future<PickedFile?> camera();

  /// Any files; empty when cancelled.
  Future<List<PickedFile>> files();
}

final mediaPickerProvider = Provider<MediaPicker>((ref) => DeviceMediaPicker());

/// [MediaPicker] on the phone: image_picker for photos (made no bigger than
/// a message sends), file_picker for files.
class DeviceMediaPicker implements MediaPicker {
  final _images = ip.ImagePicker();

  static const _side = AttachmentLimits.imageMaxSide * 1.0;

  PickedFile _picked(ip.XFile f) => (path: f.path, name: f.name);

  @override
  Future<List<PickedFile>> photos() async => [
    for (final f in await _images.pickMultiImage(
      maxWidth: _side,
      maxHeight: _side,
      imageQuality: AttachmentLimits.imageQuality,
      limit: AttachmentLimits.maxPerMessage,
      requestFullMetadata: false,
    ))
      _picked(f),
  ];

  @override
  Future<PickedFile?> camera() async {
    final f = await _images.pickImage(
      source: ip.ImageSource.camera,
      maxWidth: _side,
      maxHeight: _side,
      imageQuality: AttachmentLimits.imageQuality,
      requestFullMetadata: false,
    );
    return f == null ? null : _picked(f);
  }

  @override
  Future<List<PickedFile>> files() async {
    final picked = await fp.FilePicker.pickFiles();
    final out = <PickedFile>[];
    for (final f in picked) {
      final path = f.path;
      if (path != null) {
        out.add((path: path, name: f.name));
        continue;
      }
      // Not a local file (a document provider's): copied out first.
      final dir = await Directory.systemTemp.createTemp('pick');
      final copy = '${dir.path}/${f.name}';
      await f.xFile.saveTo(copy);
      out.add((path: copy, name: f.name));
    }
    return out;
  }
}

// -- Voice in -----------------------------------------------------------------

/// A recording: its bytes and type.
typedef Recording = ({Uint8List bytes, String mimeType});

/// The microphone. Tests swap it.
abstract interface class VoiceRecorder {
  /// Starts recording; false when the microphone is not allowed.
  Future<bool> start();

  /// Stops and returns what was recorded (null when nothing was).
  Future<Recording?> stop();

  /// Stops and throws the recording away.
  Future<void> cancel();
}

final voiceRecorderProvider = Provider<VoiceRecorder>((ref) {
  final r = DeviceVoiceRecorder();
  ref.onDispose(r.dispose);
  return r;
});

/// [VoiceRecorder] on the phone (the record package): AAC in an MP4
/// container, mono, 16 kHz, which every speech-to-text provider takes and
/// keeps a minute under 300 KB.
class DeviceVoiceRecorder implements VoiceRecorder {
  rec.AudioRecorder? _recorder;
  String? _path;

  rec.AudioRecorder get _r => _recorder ??= rec.AudioRecorder();

  @override
  Future<bool> start() async {
    if (!await _r.hasPermission()) return false;
    final dir = await Directory.systemTemp.createTemp('voice');
    final path = _path = '${dir.path}/voice.m4a';
    await _r.start(
      const rec.RecordConfig(
        encoder: rec.AudioEncoder.aacLc,
        sampleRate: 16000,
        bitRate: 32000,
        numChannels: 1,
      ),
      path: path,
    );
    return true;
  }

  @override
  Future<Recording?> stop() async {
    final path = await _r.stop() ?? _path;
    _path = null;
    if (path == null) return null;
    final file = File(path);
    if (!file.existsSync()) return null;
    final bytes = await file.readAsBytes();
    await file.parent.delete(recursive: true);
    return bytes.isEmpty ? null : (bytes: bytes, mimeType: 'audio/mp4');
  }

  @override
  Future<void> cancel() async {
    await _r.cancel();
    final path = _path;
    _path = null;
    if (path != null && File(path).parent.existsSync()) {
      await File(path).parent.delete(recursive: true);
    }
  }

  Future<void> dispose() async => _recorder?.dispose();
}

/// What a bot's machine can do with voice: speech to text for the composer
/// and Read aloud (Hermes's voice settings, without their keys).
final botVoiceProvider = FutureProvider.family<api.BotVoice, String>(
  (ref, botId) =>
      manage(() => ref.watch(apiClientProvider).getBotVoice(id: botId)),
);

/// Turns [recording] into text on the bot's machine. Empty when nothing was
/// said.
Future<String> transcribe(
  api.ApiClient client,
  String botId,
  Recording recording,
) async {
  final t = await manage(
    () => client.transcribeBotVoice(
      id: botId,
      body: api.VoiceClip(
        audio: base64Encode(recording.bytes),
        mimeType: recording.mimeType,
      ),
    ),
  );
  return t.text.trim();
}

// -- Read aloud ---------------------------------------------------------------

/// The speaker. Tests swap it.
abstract interface class AudioPlayback {
  /// Plays [bytes]; completes when playing ends or is stopped.
  Future<void> play(Uint8List bytes, String mimeType);

  Future<void> stop();
}

final audioPlaybackProvider = Provider<AudioPlayback>((ref) {
  final p = DeviceAudioPlayback();
  ref.onDispose(p.dispose);
  return p;
});

/// [AudioPlayback] on the phone (audioplayers), from a temporary file.
class DeviceAudioPlayback implements AudioPlayback {
  ap.AudioPlayer? _player;
  Completer<void>? _done;
  StreamSubscription<void>? _complete;

  @override
  Future<void> play(Uint8List bytes, String mimeType) async {
    await stop();
    final player = _player ??= ap.AudioPlayer();
    _complete ??= player.onPlayerComplete.listen((_) => _finish());
    final dir = await Directory.systemTemp.createTemp('speak');
    final ext = switch (mimeType) {
      'audio/mpeg' || 'audio/mp3' => 'mp3',
      'audio/ogg' || 'audio/opus' => 'ogg',
      'audio/wav' || 'audio/x-wav' => 'wav',
      'audio/mp4' || 'audio/aac' => 'm4a',
      _ => 'audio',
    };
    final file = File('${dir.path}/speech.$ext');
    await file.writeAsBytes(bytes);
    final done = _done = Completer<void>();
    await player.play(ap.DeviceFileSource(file.path, mimeType: mimeType));
    await done.future;
    if (dir.existsSync()) await dir.delete(recursive: true);
  }

  void _finish() {
    final d = _done;
    _done = null;
    if (d != null && !d.isCompleted) d.complete();
  }

  @override
  Future<void> stop() async {
    await _player?.stop();
    _finish();
  }

  Future<void> dispose() async {
    await _complete?.cancel();
    await _player?.dispose();
  }
}

/// Why Read aloud could not play.
sealed class ReadAloudProblem {
  const ReadAloudProblem();
}

/// The bot's machine has no voice for it (turned off, or not set up).
final class ReadAloudUnavailable extends ReadAloudProblem {
  const ReadAloudUnavailable(this.reason);
  final String? reason;
}

/// Hermes or the network failed; [error] says how.
final class ReadAloudFailed extends ReadAloudProblem {
  const ReadAloudFailed(this.error);
  final Object error;
}

/// Hermes speaks at most this much at once (the companion's cap).
const readAloudMaxChars = 20000;

/// Which message is being read aloud, and whether its audio is on its way.
typedef ReadAloudState = ({String? messageId, bool loading});

/// Read aloud of bot messages: one at a time; reading another stops the
/// first.
class ReadAloud extends Notifier<ReadAloudState> {
  /// Each start counts, so a stop or a newer start wins over a late reply.
  var _generation = 0;

  @override
  ReadAloudState build() => (messageId: null, loading: false);

  /// Reads [text] of [messageId] aloud with [botId]'s voice, or stops it
  /// when it is the one playing. Returns why it could not, if so.
  Future<ReadAloudProblem?> toggle({
    required String botId,
    required String messageId,
    required String text,
  }) async {
    final playback = ref.read(audioPlaybackProvider);
    final gen = ++_generation;
    if (state.messageId == messageId) {
      state = (messageId: null, loading: false);
      await playback.stop();
      return null;
    }
    if (state.messageId != null) await playback.stop();
    state = (messageId: messageId, loading: true);
    final client = ref.read(apiClientProvider);
    try {
      api.BotVoice? voice;
      try {
        voice = await ref.read(botVoiceProvider(botId).future);
      } on RemoteError {
        // Hermes cannot say: try anyway, and report what speaking says.
        ref.invalidate(botVoiceProvider(botId));
      }
      final readAloud = voice?.readAloud;
      if (readAloud != null && !readAloud.available) {
        _idle(gen);
        return ReadAloudUnavailable(readAloud.reason);
      }
      final spoken = await manage(
        () => client.speakBotVoice(
          id: botId,
          body: api.SpeakRequest(
            text: text.length > readAloudMaxChars
                ? text.substring(0, readAloudMaxChars)
                : text,
          ),
        ),
      );
      if (gen != _generation) return null;
      state = (messageId: messageId, loading: false);
      await playback.play(base64Decode(spoken.audio), spoken.mimeType);
      _idle(gen);
      return null;
    } on RemoteError catch (e) {
      _idle(gen);
      return gen == _generation ? ReadAloudFailed(e) : null;
    } on Object catch (e) {
      // The player could not play it.
      _idle(gen);
      return gen == _generation ? ReadAloudFailed(e) : null;
    }
  }

  /// Stops whatever is being read (the chat it is in closed).
  Future<void> stop() async {
    if (!ref.mounted || state.messageId == null) return;
    _generation++;
    state = (messageId: null, loading: false);
    await ref.read(audioPlaybackProvider).stop();
  }

  void _idle(int gen) {
    if (ref.mounted && gen == _generation) {
      state = (messageId: null, loading: false);
    }
  }
}

final readAloudProvider = NotifierProvider<ReadAloud, ReadAloudState>(
  ReadAloud.new,
);
