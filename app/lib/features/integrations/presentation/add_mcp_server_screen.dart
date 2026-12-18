import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../data/remote/management.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../bots/application/bots_providers.dart';
import '../../capabilities/application/capabilities_providers.dart';
import '../../settings/presentation/control_widgets.dart';
import '../application/integrations_providers.dart';
import 'integrations_widgets.dart';
import 'mcp_sign_in.dart';

enum _Kind { remote, local }

/// A name Hermes takes for an MCP server.
final mcpNamePattern = RegExp(r'^[A-Za-z0-9][A-Za-z0-9_-]{0,63}$');

/// Adds an MCP server: one of the suggestions, or any server by its address
/// (with a token, or signed in with OAuth) or by the command that runs it on
/// the machine. For one bot ([botId]) or every bot.
class AddMcpServerScreen extends ConsumerStatefulWidget {
  const AddMcpServerScreen({super.key, this.botId});

  final String? botId;

  @override
  ConsumerState<AddMcpServerScreen> createState() => _AddMcpServerScreenState();
}

class _EnvRow {
  final key = TextEditingController();
  final value = TextEditingController();

  void dispose() {
    key.dispose();
    value.dispose();
  }
}

class _AddMcpServerScreenState extends ConsumerState<AddMcpServerScreen> {
  final _name = TextEditingController();
  final _url = TextEditingController();
  final _token = TextEditingController();
  final _command = TextEditingController();
  final _args = TextEditingController();
  final _env = <_EnvRow>[];
  _Kind _kind = _Kind.remote;
  api.McpServerCreateAuth _auth = api.McpServerCreateAuth.none;
  late bool _onlyThisBot = widget.botId != null;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in [_name, _url, _token, _command, _args]) {
      c.dispose();
    }
    for (final r in _env) {
      r.dispose();
    }
    super.dispose();
  }

  void _use(api.McpCatalogEntry e) => setState(() {
    _name.text = e.id;
    _kind = _Kind.remote;
    _url.text = e.url ?? '';
    _auth = switch (e.auth) {
      api.McpCatalogEntryAuth.header => api.McpServerCreateAuth.header,
      api.McpCatalogEntryAuth.oauth => api.McpServerCreateAuth.oauth,
      _ => api.McpServerCreateAuth.none,
    };
  });

  bool get _valid {
    if (!mcpNamePattern.hasMatch(_name.text.trim())) return false;
    if (_kind == _Kind.local) return _command.text.trim().isNotEmpty;
    final url = Uri.tryParse(_url.text.trim());
    if (url == null || !(url.isScheme('https') || url.isScheme('http'))) {
      return false;
    }
    return _auth != api.McpServerCreateAuth.header ||
        _token.text.trim().isNotEmpty;
  }

  Future<void> _add() async {
    final l10n = AppLocalizations.of(context);
    final name = _name.text.trim();
    final bots = _onlyThisBot && widget.botId != null ? [widget.botId!] : null;
    setState(() => _busy = true);
    try {
      final body = _kind == _Kind.remote
          ? api.McpServerCreate(
              name: name,
              url: _url.text.trim(),
              auth: _auth,
              bearerToken: _auth == api.McpServerCreateAuth.header
                  ? _token.text.trim()
                  : null,
              bots: bots,
            )
          : api.McpServerCreate(
              name: name,
              command: _command.text.trim(),
              args: [
                for (final a in _args.text.split('\n'))
                  if (a.trim().isNotEmpty) a.trim(),
              ],
              env: {
                for (final r in _env)
                  if (r.key.text.trim().isNotEmpty)
                    r.key.text.trim(): r.value.text,
              },
              bots: bots,
            );
      final r = await manage(
        () => ref.read(apiClientProvider).addMcpServer(body: body),
      );
      if (r.restartRequired) {
        ref.read(integrationsRestartProvider.notifier).mark();
      }
      ref.invalidate(mcpServersProvider);
      if (!mounted) return;
      if (_kind == _Kind.remote && _auth == api.McpServerCreateAuth.oauth) {
        await signInToMcpServer(
          context,
          name: name,
          bot: r.added.contains(widget.botId) ? widget.botId! : r.added.first,
        );
      }
      if (!mounted) return;
      showControlDone(context, l10n.integMcpAdded(name));
      context.pop();
    } on Object catch (e) {
      if (mounted) showControlError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final catalog = ref.watch(mcpCatalogProvider).value ?? const [];
    final bot = widget.botId == null
        ? null
        : (ref.watch(botsProvider).value ?? const <api.Bot>[])
              .where((b) => b.id == widget.botId)
              .firstOrNull;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.integMcpAdd)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, DsSpacing.l),
        children: [
          if (catalog.isNotEmpty) ...[
            DsSectionLabel(l10n.integMcpSuggestions),
            for (final (i, e) in catalog.indexed)
              ControlRow(
                key: ValueKey('suggest-${e.id}'),
                title: e.name,
                subtitle: [
                  e.description,
                  switch (e.auth) {
                    api.McpCatalogEntryAuth.oauth => l10n.integMcpAuthOauth,
                    api.McpCatalogEntryAuth.header => l10n.integMcpAuthToken,
                    _ => l10n.integMcpAuthNone,
                  },
                ].join(' · '),
                divider: i != catalog.length - 1,
                onTap: () => _use(e),
                trailing: Icon(
                  _name.text == e.id
                      ? Icons.check_circle
                      : Icons.add_circle_outline,
                  color: _name.text == e.id ? p.accent : p.textMuted,
                ),
              ),
          ],
          DsSectionLabel(l10n.integMcpServer),
          FieldLabel(l10n.integMcpName),
          TextField(
            key: const ValueKey('mcp-name'),
            controller: _name,
            autocorrect: false,
            style: DsTheme.mono(context, size: 15),
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(hintText: l10n.integMcpNameHint),
          ),
          const SizedBox(height: 14),
          DsSegmented<_Kind>(
            segments: [
              DsSegment(_Kind.remote, l10n.integMcpRemote),
              DsSegment(_Kind.local, l10n.integMcpLocal),
            ],
            selected: _kind,
            onChanged: (k) => setState(() => _kind = k),
          ),
          if (_kind == _Kind.remote)
            ..._remote(context)
          else
            ..._local(context),
          if (widget.botId != null) ...[
            DsSectionLabel(l10n.integMcpFor),
            DsSegmented<bool>(
              segments: [
                DsSegment(true, bot?.displayName ?? widget.botId!),
                DsSegment(false, l10n.controlCapAllBots),
              ],
              selected: _onlyThisBot,
              onChanged: (v) => setState(() => _onlyThisBot = v),
            ),
          ],
          const SizedBox(height: 20),
          FilledButton(
            key: const ValueKey('mcp-add'),
            onPressed: _busy || !_valid ? null : _add,
            child: Text(l10n.integMcpAddButton),
          ),
          FieldHelp(l10n.integMcpRestartHint),
        ],
      ),
    );
  }

  List<Widget> _remote(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return [
      FieldLabel(l10n.integMcpUrl),
      TextField(
        key: const ValueKey('mcp-url'),
        controller: _url,
        autocorrect: false,
        keyboardType: TextInputType.url,
        style: DsTheme.mono(context, size: 15),
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(hintText: l10n.integMcpUrlHint),
      ),
      FieldLabel(l10n.integMcpAuth),
      DsSegmented<api.McpServerCreateAuth>(
        segments: [
          DsSegment(api.McpServerCreateAuth.none, l10n.integMcpAuthNoneShort),
          DsSegment(
            api.McpServerCreateAuth.header,
            l10n.integMcpAuthTokenShort,
          ),
          DsSegment(api.McpServerCreateAuth.oauth, l10n.integMcpAuthOauthShort),
        ],
        selected: _auth,
        onChanged: (a) => setState(() => _auth = a),
      ),
      if (_auth == api.McpServerCreateAuth.header) ...[
        FieldLabel(l10n.integMcpToken),
        SecretField(
          key: const ValueKey('mcp-token'),
          controller: _token,
          onChanged: (_) => setState(() {}),
        ),
        FieldHelp(l10n.integMcpTokenHint),
      ],
      if (_auth == api.McpServerCreateAuth.oauth)
        FieldHelp(l10n.integMcpOauthHint),
    ];
  }

  List<Widget> _local(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return [
      FieldLabel(l10n.integMcpCommand),
      TextField(
        key: const ValueKey('mcp-command'),
        controller: _command,
        autocorrect: false,
        style: DsTheme.mono(context, size: 15),
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(hintText: l10n.integMcpCommandHint),
      ),
      FieldLabel(l10n.integMcpArgs),
      TextField(
        key: const ValueKey('mcp-args'),
        controller: _args,
        autocorrect: false,
        minLines: 2,
        maxLines: 6,
        style: DsTheme.mono(context, size: 15),
        decoration: InputDecoration(hintText: l10n.integMcpArgsHint),
      ),
      FieldLabel(l10n.integMcpEnv),
      for (final (i, r) in _env.indexed)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  key: ValueKey('env-key-$i'),
                  controller: r.key,
                  autocorrect: false,
                  style: DsTheme.mono(context, size: 14),
                  decoration: InputDecoration(hintText: l10n.integMcpEnvKey),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SecretField(
                  key: ValueKey('env-value-$i'),
                  controller: r.value,
                  hintText: l10n.integMcpEnvValue,
                ),
              ),
              IconButton(
                tooltip: l10n.integRemove,
                icon: const Icon(Icons.close_rounded),
                onPressed: () => setState(() => _env.removeAt(i).dispose()),
              ),
            ],
          ),
        ),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          key: const ValueKey('env-add'),
          onPressed: () => setState(() => _env.add(_EnvRow())),
          icon: const Icon(Icons.add_rounded),
          label: Text(l10n.integMcpEnvAdd),
        ),
      ),
    ];
  }
}
