import 'package:companion_api/companion_api.dart' as api;
import 'package:design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/gen/app_localizations.dart';
import '../../bots/application/bots_providers.dart';
import '../../integrations/presentation/integrations_widgets.dart';
import '../../shared/error_state_view.dart';
import '../../tasks/presentation/task_format.dart';
import '../application/library_providers.dart';
import 'library_item_screen.dart';

/// The Library: the files and images the bots made or received, for every
/// bot or one ([botId]). Images in a grid, other files in a list; filters by
/// type and date. A file opens to a preview with share, the chat it came
/// from, and delete.
class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key, this.botId});

  final String? botId;

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  late String? _bot = widget.botId;
  var _filter = LibraryFilter.all;
  int? _days;

  LibraryQuery get _query => (botId: _bot, days: _days);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final bots = ref.watch(allBotsProvider).value ?? const <api.Bot>[];
    final files = ref.watch(libraryProvider(_query));
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.libraryTitle),
        actions: [
          PopupMenuButton<int>(
            key: const ValueKey('library-date'),
            tooltip: l10n.libraryDateFilter,
            icon: Icon(
              _days == null
                  ? Icons.calendar_month_outlined
                  : Icons.calendar_month,
            ),
            initialValue: _days ?? 0,
            onSelected: (d) => setState(() => _days = d == 0 ? null : d),
            itemBuilder: (context) => [
              PopupMenuItem(value: 0, child: Text(l10n.libraryAnyTime)),
              PopupMenuItem(value: 1, child: Text(l10n.libraryLastDay)),
              PopupMenuItem(value: 7, child: Text(l10n.libraryLastDays(7))),
              PopupMenuItem(value: 30, child: Text(l10n.libraryLastDays(30))),
            ],
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BotSelector(
            bots: bots,
            selected: _bot,
            onChanged: (b) => setState(() => _bot = b),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(
              spacing: 6,
              children: [
                for (final f in LibraryFilter.values)
                  DsFilterPill(
                    key: ValueKey('library-filter-${f.name}'),
                    label: _filterLabel(l10n, f),
                    selected: _filter == f,
                    onTap: () => setState(() => _filter = f),
                  ),
              ],
            ),
          ),
          Expanded(
            child: files.when(
              loading: () => DsStateView.loading(title: l10n.libraryLoading),
              error: (e, _) => ErrorStateView(
                error: e,
                onRetry: () => ref.invalidate(libraryProvider(_query)),
              ),
              data: (all) {
                final shown = [
                  for (final i in all)
                    if (libraryMatches(i, _filter)) i,
                ];
                if (shown.isEmpty) {
                  return RefreshIndicator(
                    onRefresh: () =>
                        ref.refresh(libraryProvider(_query).future),
                    child: LayoutBuilder(
                      builder: (context, box) => SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        child: SizedBox(
                          height: box.maxHeight,
                          child: DsStateView(
                            icon: Icons.photo_library_outlined,
                            title: l10n.libraryEmptyTitle,
                            message: l10n.libraryEmptyMessage,
                          ),
                        ),
                      ),
                    ),
                  );
                }
                return _LibraryBody(
                  items: shown,
                  bots: {for (final b in bots) b.id: b},
                  showBot: _bot == null,
                  onRefresh: () => ref.refresh(libraryProvider(_query).future),
                  onOpen: (item) => _open(item),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _open(api.LibraryItem item) async {
    final deleted = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => LibraryItemScreen(item: item)),
    );
    if (deleted ?? false) ref.invalidate(libraryProvider);
  }

  static String _filterLabel(AppLocalizations l10n, LibraryFilter f) =>
      switch (f) {
        LibraryFilter.all => l10n.libraryFilterAll,
        LibraryFilter.images => l10n.libraryFilterImages,
        LibraryFilter.documents => l10n.libraryFilterDocuments,
        LibraryFilter.media => l10n.libraryFilterMedia,
        LibraryFilter.other => l10n.libraryFilterOther,
      };
}

class _LibraryBody extends StatelessWidget {
  const _LibraryBody({
    required this.items,
    required this.bots,
    required this.showBot,
    required this.onRefresh,
    required this.onOpen,
  });

  final List<api.LibraryItem> items;
  final Map<String, api.Bot> bots;
  final bool showBot;
  final Future<void> Function() onRefresh;
  final ValueChanged<api.LibraryItem> onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final images = [
      for (final i in items)
        if (libraryPreviewOf(i) == LibraryPreview.image) i,
    ];
    final files = [
      for (final i in items)
        if (libraryPreviewOf(i) != LibraryPreview.image) i,
    ];
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          if (images.isNotEmpty) ...[
            if (files.isNotEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: DsSectionLabel(l10n.libraryImages(images.length)),
                ),
              ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              sliver: SliverGrid.builder(
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 128,
                  mainAxisSpacing: 4,
                  crossAxisSpacing: 4,
                ),
                itemCount: images.length,
                itemBuilder: (context, i) =>
                    _Thumb(item: images[i], onTap: () => onOpen(images[i])),
              ),
            ),
          ],
          if (files.isNotEmpty) ...[
            if (images.isNotEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: DsSectionLabel(l10n.libraryFiles(files.length)),
                ),
              ),
            SliverList.builder(
              itemCount: files.length,
              itemBuilder: (context, i) => _FileRow(
                item: files[i],
                botName: showBot
                    ? bots[files[i].botId]?.displayName ?? files[i].botId
                    : null,
                onTap: () => onOpen(files[i]),
              ),
            ),
          ],
          const SliverToBoxAdapter(child: SizedBox(height: DsSpacing.l)),
        ],
      ),
    );
  }
}

/// An image of the grid, fetched from the machine.
class _Thumb extends ConsumerWidget {
  const _Thumb({required this.item, required this.onTap});

  final api.LibraryItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = DsPalette.of(context);
    final bytes = ref.watch(libraryFileProvider((item.botId, item.path)));
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return Semantics(
      button: true,
      label: item.name,
      excludeSemantics: true,
      child: Material(
        color: p.surface,
        borderRadius: BorderRadius.circular(8),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey('library-item-${item.path}'),
          onTap: onTap,
          child: bytes.when(
            data: (b) => Image.memory(
              b,
              fit: BoxFit.cover,
              cacheWidth: (128 * dpr).round(),
              errorBuilder: (_, _, _) =>
                  Icon(Icons.broken_image_outlined, color: p.textMuted),
            ),
            loading: () => const SizedBox.expand(),
            error: (_, _) =>
                Icon(Icons.image_not_supported_outlined, color: p.textMuted),
          ),
        ),
      ),
    );
  }
}

IconData libraryIcon(api.LibraryItem item) => switch (item.kind) {
  api.LibraryKind.image => Icons.image_outlined,
  api.LibraryKind.audio => Icons.audiotrack_outlined,
  api.LibraryKind.video => Icons.movie_outlined,
  api.LibraryKind.archive => Icons.folder_zip_outlined,
  api.LibraryKind.document =>
    item.mimeType == 'application/pdf'
        ? Icons.picture_as_pdf_outlined
        : Icons.description_outlined,
  _ => Icons.insert_drive_file_outlined,
};

/// A file's size, short ("820 B", "14 KB", "2.4 MB").
String librarySize(BuildContext context, int bytes) {
  final l10n = AppLocalizations.of(context);
  final locale = Localizations.localeOf(context).toString();
  if (bytes < 1024) return l10n.librarySizeBytes(bytes);
  if (bytes < 1024 * 1024) {
    return l10n.librarySizeKb(
      NumberFormat('#,##0', locale).format(bytes / 1024),
    );
  }
  return l10n.librarySizeMb(
    NumberFormat('#,##0.0', locale).format(bytes / (1024 * 1024)),
  );
}

class _FileRow extends StatelessWidget {
  const _FileRow({required this.item, required this.onTap, this.botName});

  final api.LibraryItem item;
  final String? botName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = DsPalette.of(context);
    final parts = [
      ?botName,
      taskWhen(context, item.at),
      librarySize(context, item.size),
    ];
    return InkWell(
      key: ValueKey('library-item-${item.path}'),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            DsIconTile(icon: libraryIcon(item), tone: DsTone.accent, size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: p.text,
                    ),
                  ),
                  Text(
                    parts.reduce(l10n.tasksJoin),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: p.textMuted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
