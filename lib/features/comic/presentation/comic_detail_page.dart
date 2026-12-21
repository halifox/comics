import 'package:cached_network_image/cached_network_image.dart';
import 'package:comics/copy_manga/copy_manga.dart';
import 'package:comics/features/catalog/presentation/comic_catalog_page.dart';
import 'package:comics/features/discovery/presentation/home_feed_widgets.dart';
import 'package:comics/features/library/data/library_database.dart';
import 'package:comics/features/reader/presentation/chapter_reader_page.dart';
import 'package:comics/features/reader/presentation/continue_reading_button.dart';
import 'package:comics/shared/presentation/widgets/ambient_glow_background.dart';
import 'package:comics/shared/presentation/widgets/cached_image_feedback.dart';
import 'package:comics/shared/presentation/widgets/page_columns.dart';
import 'package:comics/shared/presentation/widgets/page_toolbar_layout.dart';
import 'package:comics/shared/presentation/widgets/pane_grid.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'comic_author_names.dart';
import 'comic_chapter_list_page.dart';

final comicInfoProvider = FutureProvider.family<ComicInfoResultDto, String>(
  (ref, comicId) => ref.watch(comicsApiProvider).comicInfo(comicId: comicId),
);

final comicLibraryItemProvider = StreamProvider.family((ref, String pathWord) {
  return ref.watch(libraryDatabaseProvider).watchComic(pathWord: pathWord);
});

final comicLatestProgressProvider = StreamProvider.family((
  ref,
  String pathWord,
) {
  return ref
      .watch(libraryDatabaseProvider)
      .watchLatestComicProgress(comicPathWord: pathWord);
});

bool hasStripTheme({required ComicInfoDto comic}) => comic.themes.any(
  (theme) =>
      const {'条漫', '條漫', 'webtoon'}.contains(theme.name.trim().toLowerCase()) ||
      const {
        'tiaoman',
        'webtoon',
      }.contains(theme.pathWord.trim().toLowerCase()),
);

void openComicDetails(
  BuildContext context, {
  required String comicId,
  required String cover,
  required Object heroTag,
}) {
  if (comicId.isEmpty) return;
  Navigator.of(context).push<void>(
    CupertinoPageRoute<void>(
      builder: (_) =>
          ComicDetailPage(comicId: comicId, cover: cover, heroTag: heroTag),
    ),
  );
}

class ComicDetailPage extends HookConsumerWidget {
  const ComicDetailPage({
    required this.comicId,
    required this.cover,
    required this.heroTag,
    super.key,
  });

  final String comicId;
  final String cover;
  final Object heroTag;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final toolbar = PageToolbarLayout.of(context);
    final info = ref.watch(comicInfoProvider(comicId));
    final libraryItemState = ref.watch(comicLibraryItemProvider(comicId));
    final latestProgressState = ref.watch(comicLatestProgressProvider(comicId));
    final scrollController = useScrollController();
    Future<void> toggleFavorite({required ComicInfoDto comic}) async {
      await ref
          .read(libraryDatabaseProvider)
          .toggleFavorite(
            comic: ComicMetadata(
              pathWord: comic.pathWord,
              name: comic.name,
              cover: comic.cover,
              author: comicAuthorNames(authors: comic.authors),
            ),
          );
    }

    Widget poster({Alignment alignment = Alignment.center}) => Align(
      alignment: alignment,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 410),
        child: Hero(
          tag: heroTag,
          child: ClipRRect(
            borderRadius: const BorderRadius.all(Radius.circular(12)),
            child: CachedNetworkImage(
              imageUrl: cover,
              width: double.infinity,
              fit: BoxFit.contain,
              progressIndicatorBuilder: buildCachedImageLoading,
              errorWidget: buildCachedImageError,
            ),
          ),
        ),
      ),
    );

    return GlassScaffold(
      edgeToEdge: true,
      contentAwareBrightness: true,
      statusBarStyle: GlassStatusBarStyle.auto,
      topEdgeFade: false,
      background: const AmbientGlowBackground(),
      appBar: GlassAppBar(
        toolbarHeight: toolbar.height,
        padding: toolbar.padding,
        leading: GlassIconButton(
          icon: const Icon(CupertinoIcons.chevron_back),
          semanticLabel: '返回',
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          libraryItemState.when(
            data: (libraryItem) => info.when(
              data: (detail) => GlassIconButton(
                icon: Icon(
                  libraryItem?.isFavorite ?? false
                      ? CupertinoIcons.rectangle_stack_fill
                      : CupertinoIcons.rectangle_stack_badge_plus,
                ),
                semanticLabel: libraryItem?.isFavorite ?? false ? '取消收藏' : '收藏',
                onPressed: () => toggleFavorite(comic: detail.comic),
              ),
              loading: () => const SizedBox(
                width: 44,
                height: 44,
                child: Center(child: GlassProgressIndicator.circular(size: 20)),
              ),
              error: (error, stackTrace) => GlassIconButton(
                icon: const Icon(CupertinoIcons.refresh),
                onPressed: () {
                  ref.invalidate(comicInfoProvider(comicId));
                },
              ),
            ),
            loading: () => const SizedBox(
              width: 44,
              height: 44,
              child: Center(child: GlassProgressIndicator.circular(size: 20)),
            ),
            error: (error, stackTrace) => GlassIconButton(
              icon: const Icon(CupertinoIcons.refresh),
              onPressed: () {
                ref.invalidate(comicLibraryItemProvider(comicId));
              },
            ),
          ),
        ],
      ),
      body: PageColumns(
        leadingFlex: 1,
        bodyFlex: 2,
        maxWidth: 1260,
        leading: SafeArea(
          minimum: EdgeInsets.fromLTRB(24, 64 + toolbar.extraHeight, 16, 24),
          child: poster(alignment: Alignment.topCenter),
        ),
        buildBody: (context, hasCoverColumn) => CustomScrollView(
          key: const PageStorageKey('comic-detail-scroll'),
          controller: scrollController,
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          slivers: [
            SliverToBoxAdapter(
              child: SizedBox(
                height:
                    MediaQuery.paddingOf(context).top +
                    58 +
                    toolbar.extraHeight,
              ),
            ),
            if (!hasCoverColumn)
              SliverLayoutBuilder(
                builder: (context, constraints) => SliverToBoxAdapter(
                  child: SizedBox(
                    height: (constraints.viewportMainAxisExtent * .52).clamp(
                      180.0,
                      450.0,
                    ),
                    child: poster(),
                  ),
                ),
              ),
            info.when(
              data: (data) {
                final comic = data.comic;
                final statusIcon = switch (comic.status.display) {
                  '已完結' => CupertinoIcons.checkmark_seal,
                  '連載中' => CupertinoIcons.clock,
                  _ => CupertinoIcons.info_circle,
                };
                return SliverToBoxAdapter(
                  child: PanePadding(
                    top: hasCoverColumn ? 8 : 24,
                    bottom: 40 + MediaQuery.paddingOf(context).bottom,
                    maxContentWidth: 780,
                    child: Column(
                      spacing: 8,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          comic.name,
                          style: TextStyle(
                            color: CupertinoColors.label.resolveFrom(context),
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                            height: 1.16,
                            letterSpacing: -.7,
                          ),
                        ),
                        Text(
                          comic.brief,
                          style: TextStyle(
                            color: CupertinoColors.secondaryLabel.resolveFrom(
                              context,
                            ),
                            fontSize: 15,
                            height: 1.55,
                          ),
                        ),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: comic.authors
                              .map(
                                (author) => GlassChip(
                                  icon: const Icon(CupertinoIcons.person),
                                  label: author.name,
                                  onTap: () {
                                    Navigator.of(context).push(
                                      CupertinoPageRoute(
                                        builder: (_) => ComicCatalogPage(
                                          title: author.name,
                                          author: author.pathWord,
                                          showActions: false,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              )
                              .toList(),
                        ),
                        Wrap(
                          spacing: 14,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            for (final (icon, label) in [
                              (statusIcon, comic.status.display),
                              (CupertinoIcons.calendar, comic.datetimeUpdated),
                              (CupertinoIcons.globe, comic.region.display),
                            ])
                              Text.rich(
                                TextSpan(
                                  children: [
                                    WidgetSpan(
                                      alignment: PlaceholderAlignment.middle,
                                      child: Icon(icon, size: 14),
                                    ),
                                    TextSpan(text: ' $label'),
                                  ],
                                ),
                                style: TextStyle(
                                  color: CupertinoColors.secondaryLabel
                                      .resolveFrom(context),
                                  fontSize: 14,
                                ),
                              ),
                          ],
                        ),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: comic.themes
                              .map(
                                (theme) => GlassChip(
                                  icon: const Icon(CupertinoIcons.tag),
                                  label: theme.name,
                                  onTap: () {
                                    Navigator.of(context).push(
                                      CupertinoPageRoute(
                                        builder: (_) => ComicCatalogPage(
                                          title: theme.name,
                                          theme: theme.pathWord,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              )
                              .toList(),
                        ),
                        if (latestProgressState.value case final progress?)
                          ContinueReadingButton(
                            padding: EdgeInsets.zero,
                            title: '继续上次阅读',
                            subtitle:
                                '${progress.groupName} · ${progress.chapterName} · 第 ${progress.pageIndex + 1} 页',
                            onTap: () => Navigator.of(context).push<void>(
                              CupertinoPageRoute<void>(
                                builder: (_) => ChapterReaderPage(
                                  comicId: comic.pathWord,
                                  hasStripTheme: hasStripTheme(comic: comic),
                                  comicName: comic.name,
                                  comicCover: comic.cover,
                                  comicAuthor: comicAuthorNames(
                                    authors: comic.authors,
                                  ),
                                  groupName: progress.groupName,
                                  groupPathWord: progress.groupPathWord,
                                  chapterId: progress.chapterId,
                                  chapterName: progress.chapterName,
                                  initialPageIndex: progress.pageIndex,
                                ),
                              ),
                            ),
                          ),
                        Text(
                          '篇章',
                          style: TextStyle(
                            color: CupertinoColors.label.resolveFrom(context),
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        GlassGroupedSection(
                          margin: .zero,
                          children: data.groups.values.map((group) {
                            return GlassListTile(
                              subtitle: Text('${group.count}话'),
                              title: Text(group.name),
                              onTap: () {
                                Navigator.of(context).push(
                                  CupertinoPageRoute(
                                    builder: (_) => ComicChapterListPage(
                                      comicId: comicId,
                                      hasStripTheme: hasStripTheme(
                                        comic: comic,
                                      ),
                                      comicName: comic.name,
                                      comicCover: comic.cover,
                                      comicAuthor: comicAuthorNames(
                                        authors: comic.authors,
                                      ),
                                      groupName: group.name,
                                      groupPathWord: group.pathWord,
                                    ),
                                  ),
                                );
                              },
                              leading: const Icon(CupertinoIcons.book),
                              trailing: GlassListTile.chevron,
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                );
              },
              loading: () => const ContentStateSliver.loading(),
              error: (error, stackTrace) => ContentStateSliver.error(
                error: error,
                onRetry: () => ref.invalidate(comicInfoProvider(comicId)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
