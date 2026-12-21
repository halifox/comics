import 'package:cached_network_image/cached_network_image.dart';
import 'package:comics/copy_manga/copy_manga.dart';
import 'package:comics/features/discovery/presentation/home_feed_widgets.dart';
import 'package:comics/features/library/data/library_database.dart';
import 'package:comics/features/reader/presentation/chapter_reader_page.dart';
import 'package:comics/features/reader/presentation/continue_reading_button.dart';
import 'package:comics/shared/presentation/hooks/glass_large_title_hook.dart';
import 'package:comics/shared/presentation/widgets/ambient_glow_background.dart';
import 'package:comics/shared/presentation/widgets/cached_image_feedback.dart';
import 'package:comics/shared/presentation/widgets/cupertino_paging_sliver_view.dart';
import 'package:comics/shared/presentation/widgets/page_columns.dart';
import 'package:comics/shared/presentation/widgets/page_toolbar_layout.dart';
import 'package:comics/shared/presentation/widgets/pane_grid.dart';
import 'package:flutter/cupertino.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:riverpod_paging_utils/riverpod_paging_utils.dart';

typedef ComicChapterListQuery = ({String comicId, String groupPathWord});
typedef ComicGroupProgressKey = ({String comicPathWord, String groupPathWord});

final comicGroupProgressProvider =
    StreamProvider.family<ComicReadingProgress?, ComicGroupProgressKey>((
      ref,
      key,
    ) {
      return ref
          .watch(libraryDatabaseProvider)
          .watchGroupProgress(
            comicPathWord: key.comicPathWord,
            groupPathWord: key.groupPathWord,
          );
    });

final comicChapterProgressesProvider =
    StreamProvider.family<
      Map<String, ComicReadingProgress>,
      ComicGroupProgressKey
    >((ref, key) {
      return ref
          .watch(libraryDatabaseProvider)
          .watchChapterProgresses(
            comicPathWord: key.comicPathWord,
            groupPathWord: key.groupPathWord,
          );
    });

final comicChapterListProvider =
    AsyncNotifierProvider.family<
      ComicChapterListNotifier,
      PagePagingData<ChapterDto>,
      ComicChapterListQuery
    >(ComicChapterListNotifier.new);

class ComicChapterListNotifier extends AsyncNotifier<PagePagingData<ChapterDto>>
    with PagePagingNotifierMixin<ChapterDto> {
  ComicChapterListNotifier(this.query);

  static const pageSize = 100;
  final ComicChapterListQuery query;

  @override
  Future<PagePagingData<ChapterDto>> build() => fetch(page: 1);

  @override
  Future<PagePagingData<ChapterDto>> fetch({required int page}) async {
    final offset = (page - 1) * pageSize;
    final result = await ref
        .read(comicsApiProvider)
        .chapters(
          comicId: query.comicId,
          groupId: query.groupPathWord,
          limit: pageSize,
          offset: offset,
        );
    return PagePagingData(
      items: result.list,
      hasMore: offset + result.list.length < result.total,
      page: page,
    );
  }
}

class ComicChapterListPage extends HookConsumerWidget {
  const ComicChapterListPage({
    required this.comicId,
    required this.hasStripTheme,
    required this.comicName,
    required this.comicCover,
    required this.comicAuthor,
    required this.groupName,
    required this.groupPathWord,
    super.key,
  });

  final String comicId;
  final bool hasStripTheme;
  final String comicName;
  final String comicCover;
  final String comicAuthor;
  final String groupName;
  final String groupPathWord;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final toolbar = PageToolbarLayout.of(context);
    final titleController = useGlassLargeTitleController();
    final provider = comicChapterListProvider((
      comicId: comicId,
      groupPathWord: groupPathWord,
    ));
    final progressKey = (comicPathWord: comicId, groupPathWord: groupPathWord);
    final groupProgressState = ref.watch(
      comicGroupProgressProvider(progressKey),
    );
    final chapterProgressesState = ref.watch(
      comicChapterProgressesProvider(progressKey),
    );

    return GlassScaffold(
      edgeToEdge: true,
      contentAwareBrightness: true,
      statusBarStyle: GlassStatusBarStyle.auto,
      background: const AmbientGlowBackground(),
      topEdgeFade: true,
      bottomEdgeFade: true,
      topEdgeFadeExtent: 64,
      bottomEdgeFadeExtent: 64,
      headerScrollController: titleController.scrollController,
      appBar: GlassAppBar(
        toolbarHeight: toolbar.height,
        padding: toolbar.padding,
        title: Text(
          groupName,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: CupertinoColors.label.resolveFrom(context),
          ),
        ),
        centerTitle: false,
        largeTitleController: titleController,
        leading: GlassIconButton(
          icon: const Icon(CupertinoIcons.chevron_back),
          semanticLabel: '返回',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: PageColumns(
        leadingFlex: 1,
        bodyFlex: 2,
        maxWidth: 1260,
        leading: _ChapterBook(
          cover: comicCover,
          title: comicName,
          author: comicAuthor,
          group: groupName,
          toolbarClearance: 64 + toolbar.extraHeight,
        ),
        buildBody: (context, hasBookColumn) => PaneScrollView(
          maxContentWidth: 820,
          controller: titleController.scrollController,
          slivers: [
            PageLargeTitle(
              text: groupName,
              controller: titleController,
              padding: EdgeInsets.only(
                top:
                    MediaQuery.paddingOf(context).top +
                    56 +
                    toolbar.extraHeight,
                bottom: 8,
              ),
            ),
            if (!hasBookColumn)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    comicName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: CupertinoColors.secondaryLabel.resolveFrom(
                        context,
                      ),
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            if (groupProgressState.value case final progress?)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: ContinueReadingButton(
                    padding: EdgeInsets.zero,
                    title: '继续本分组上次阅读',
                    subtitle:
                        '${progress.chapterName} · 第 ${progress.pageIndex + 1} 页',
                    onTap: () => Navigator.of(context).push<void>(
                      CupertinoPageRoute<void>(
                        builder: (_) => ChapterReaderPage(
                          comicId: comicId,
                          hasStripTheme: hasStripTheme,
                          comicName: comicName,
                          comicCover: comicCover,
                          comicAuthor: comicAuthor,
                          groupName: progress.groupName,
                          groupPathWord: progress.groupPathWord,
                          chapterId: progress.chapterId,
                          chapterName: progress.chapterName,
                          initialPageIndex: progress.pageIndex,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            groupProgressState.when(
              data: (groupProgress) => chapterProgressesState.when(
                data: (chapterProgresses) => CupertinoPagingSliverView(
                  state: ref.watch(provider),
                  onLoadNext: () => ref.read(provider.notifier).loadNext(),
                  onRetry: () => ref.read(provider.notifier).forceRefresh(),
                  contentBuilder: (data, widgetCount, endItemView) {
                    if (data.items.isEmpty) {
                      return const ContentStateSliver.empty(
                        icon: CupertinoIcons.book,
                        title: '暂无集数',
                        message: '这个分组暂时没有可选择的集数',
                      );
                    }

                    return SliverPadding(
                      padding: const EdgeInsets.only(bottom: 120),
                      sliver: SliverList.builder(
                        itemCount: widgetCount,
                        itemBuilder: (context, index) {
                          if (index == widgetCount - 1) {
                            return endItemView;
                          }

                          final chapter = data.items[index];
                          final chapterProgress =
                              chapterProgresses[chapter.uuid];
                          return ComicChapterTile(
                            chapter: chapter,
                            onTap: () {
                              Navigator.of(context).push(
                                CupertinoPageRoute(
                                  builder: (_) => ChapterReaderPage(
                                    comicId: comicId,
                                    hasStripTheme: hasStripTheme,
                                    comicName: comicName,
                                    comicCover: comicCover,
                                    comicAuthor: comicAuthor,
                                    groupName: groupName,
                                    groupPathWord: groupPathWord,
                                    chapterId: chapter.uuid,
                                    chapterName: chapter.name,
                                    initialPageIndex:
                                        chapterProgress?.pageIndex ?? 0,
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
                    );
                  },
                ),
                loading: () => const ContentStateSliver.loading(),
                error: (error, stackTrace) => ContentStateSliver.error(
                  error: error,
                  onRetry: () {
                    ref.invalidate(comicChapterProgressesProvider(progressKey));
                  },
                ),
              ),
              loading: () => const ContentStateSliver.loading(),
              error: (error, stackTrace) => ContentStateSliver.error(
                error: error,
                onRetry: () {
                  ref.invalidate(comicGroupProgressProvider(progressKey));
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChapterBook extends StatelessWidget {
  const _ChapterBook({
    required this.cover,
    required this.title,
    required this.author,
    required this.group,
    required this.toolbarClearance,
  });

  final String cover;
  final String title;
  final String author;
  final String group;
  final double toolbarClearance;

  @override
  Widget build(BuildContext context) => SafeArea(
    minimum: EdgeInsets.fromLTRB(24, toolbarClearance, 16, 24),
    child: Center(
      child: SingleChildScrollView(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 280),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            spacing: 8,
            children: [
              if (cover.isNotEmpty)
                SizedBox(
                  height: (MediaQuery.sizeOf(context).height * .42).clamp(
                    140.0,
                    350.0,
                  ),
                  child: CachedNetworkImage(
                    imageUrl: cover,
                    fit: BoxFit.contain,
                    progressIndicatorBuilder: buildCachedImageLoading,
                    errorWidget: buildCachedImageError,
                  ),
                ),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (author.isNotEmpty) Text(author, textAlign: TextAlign.center),
              Text(group, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    ),
  );
}

class ComicChapterTile extends StatelessWidget {
  const ComicChapterTile({
    required this.chapter,
    required this.onTap,
    super.key,
  });

  final ChapterDto chapter;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassContainer.card(
        padding: EdgeInsets.zero,
        surfaceStyle: GlassSurfaceStyle.glass,
        child: GlassListTile(
          title: Text(chapter.name),
          trailing: GlassListTile.chevron,
          onTap: onTap,
        ),
      ),
    );
  }
}
