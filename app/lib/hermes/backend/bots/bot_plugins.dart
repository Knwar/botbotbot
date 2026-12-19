import '../../hermes_errors.dart';
import '../../rest/hermes_rest.dart';
import '../hermes_backend.dart';
import 'bot_meta.dart';
import 'hermes_json.dart';

/// The Hermes plugins every bot needs: the official mobile connector (push
/// to the phone) and ours (the pushes the connector does not send). Hermes
/// loads plugins per bot, from the bot's own `plugins/` folder, switched on
/// by its own `plugins.enabled`.
const botPlugins = ['hermes-mobile-app-connector', 'botbotbot'];

/// How to install a plugin by hand on a bot, for the step the app shows when
/// it cannot copy one.
String installCommand(String plugin, String bot) {
  final p = bot == defaultBotId ? '' : '-p $bot ';
  return plugin == 'botbotbot'
      ? 'hermes ${p}plugins install Knwar/botbotbot/hermes-plugin/botbotbot --enable'
      : 'hermes ${p}plugins install $plugin --enable';
}

/// Gives [bot] the [botPlugins] it lacks, copied from [from]'s `plugins/`
/// (else the main bot's) through Hermes's file API, switches them on in its
/// config, and asks the running gateway to load them
/// (`agent-plugins/activate`, no restart).
///
/// Returns the plugins still missing: ones neither has. A new bot needs
/// network access to install those from their source, which the app cannot
/// do for it; the "Your Hermes" screen shows the command.
Future<List<String>> ensureBotPlugins(
  HermesContext ctx,
  String bot, {
  String from = defaultBotId,
}) async {
  final home = await botHome(ctx, bot);
  final sources = [
    for (final s in {from, defaultBotId})
      if (s != bot) await botHome(ctx, s),
  ];
  final missing = <String>[];
  final present = <String>[];
  for (final plugin in botPlugins) {
    final target = '$home/plugins/$plugin';
    if (await _exists(ctx, target)) {
      present.add(plugin);
      continue;
    }
    String? source;
    for (final s in sources) {
      if (await _exists(ctx, '$s/plugins/$plugin')) {
        source = s;
        break;
      }
    }
    if (source == null) {
      missing.add(plugin);
    } else {
      await _copyTree(ctx, '$source/plugins/$plugin', target);
      present.add(plugin);
    }
  }
  if (present.isEmpty) return missing;
  final cfg = jMap(await ctx.rest.get('/api/config', bot: bot));
  final plugins = jMap(cfg['plugins']);
  final enabled = jStrings(plugins['enabled']);
  final disabled = jStrings(plugins['disabled']);
  final off = present.where((p) => !enabled.contains(p)).toList();
  if (off.isNotEmpty || present.any(disabled.contains)) {
    await ctx.rest.put(
      '/api/config',
      bot: bot,
      body: {
        'config': {
          'plugins': {
            'enabled': [...enabled, ...off],
            if (disabled.isNotEmpty)
              'disabled': [
                for (final d in disabled)
                  if (!present.contains(d)) d,
              ],
          },
        },
      },
    );
  }
  for (final plugin in present) {
    try {
      await ctx.rest.post(
        '/api/dashboard/agent-plugins/activate',
        body: {'name': plugin, 'home': home},
      );
    } on HermesHttpError {
      // The gateway loads it at its next start.
    }
  }
  return missing;
}

/// The [botPlugins] that [bot] does not have, or has switched off.
Future<List<String>> missingBotPlugins(HermesContext ctx, String bot) async {
  final home = await botHome(ctx, bot);
  final cfg = jMap(await ctx.rest.get('/api/config', bot: bot));
  final enabled = jStrings(jMap(cfg['plugins'])['enabled']);
  return [
    for (final plugin in botPlugins)
      if (!enabled.contains(plugin) ||
          !await _exists(ctx, '$home/plugins/$plugin'))
        plugin,
  ];
}

Future<bool> _exists(HermesContext ctx, String dir) async {
  try {
    await ctx.rest.get('/api/files', query: {'path': dir});
    return true;
  } on HermesHttpError catch (e) {
    if (e.status == 404 || e.status == 400) return false;
    rethrow;
  }
}

/// Copies a plugin folder file by file (`/api/files/read` then
/// `/api/files/upload`), leaving out tests, caches and hidden files.
Future<void> _copyTree(HermesContext ctx, String from, String to) async {
  final list = jMap(await ctx.rest.get('/api/files', query: {'path': from}));
  for (final e in jMaps(list['entries'])) {
    final name = jStr(e['name']) ?? '';
    final path = jStr(e['path']);
    if (path == null ||
        name.isEmpty ||
        name.startsWith('.') ||
        name == 'tests' ||
        name == '__pycache__') {
      continue;
    }
    if (e['is_directory'] == true) {
      await _copyTree(ctx, path, '$to/$name');
      continue;
    }
    final file = jMap(
      await ctx.rest.get('/api/files/read', query: {'path': path}),
    );
    final data = jStr(file['data_url']);
    if (data == null) continue;
    await ctx.rest.post(
      '/api/files/upload',
      body: {'path': '$to/$name', 'data_url': data, 'overwrite': true},
    );
  }
}
