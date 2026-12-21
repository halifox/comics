import 'package:comics/features/comic/presentation/comic_detail_page.dart';
import 'package:comics/features/discovery/presentation/home_feed_widgets.dart';
import 'package:comics/features/library/data/library_database.dart';
import 'package:comics/shared/presentation/hooks/glass_large_title_hook.dart';
import 'package:comics/shared/presentation/widgets/ambient_glow_background.dart';
import 'package:comics/shared/presentation/widgets/page_toolbar_layout.dart';
import 'package:comics/shared/presentation/widgets/pane_grid.dart';
import 'package:flutter/cupertino.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

final comicHistoryProvider = StreamProvider((ref) {
  return ref.watch(libraryDatabaseProvider).watchReadingHistory();
});

class ComicHistoryPage extends HookConsumerWidget {
  const ComicHistoryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final toolbar = PageToolbarLayout.of(context);
    final titleController = useGlassLargeTitleController();
    final history = ref.watch(comicHistoryProvider);

    Future<void> confirmClearHistory() async {
      final database = ref.read(libraryDatabaseProvider);
      final confirmed = await showGlassConfirmationDialog<bool>(
        context: context,
        title: '清空阅读历史？',
        message: '将清除历史列表中的全部记录，此操作无法撤销。',
        cancelLabel: '取消',
        actions: [
          GlassConfirmationDialogAction(
            label: '清空历史',
            isDestructive: true,
            onPressed: () =>
                Navigator.of(context, rootNavigator: true).pop(true),
          ),
        ],
      );
      if (confirmed == true) await database.clearReadingHistory();
    }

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
        title: const Text('阅读历史'),
        centerTitle: false,
        largeTitleController: titleController,
        leading: GlassIconButton(
          icon: const Icon(CupertinoIcons.chevron_back),
          semanticLabel: '返回',
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          if (history.value?.isNotEmpty ?? false)
            GlassIconButton(
              icon: const Icon(
                CupertinoIcons.trash,
                color: CupertinoColors.systemRed,
              ),
              semanticLabel: '清空阅读历史',
              onPressed: confirmClearHistory,
            ),
        ],
      ),
      body: PaneScrollView(
        controller: titleController.scrollController,
        slivers: [
          PageLargeTitle(
            text: '阅读历史',
            controller: titleController,
            padding: EdgeInsets.only(
              top: MediaQuery.paddingOf(context).top + 56 + toolbar.extraHeight,
              bottom: 8,
            ),
          ),
          history.when(
            loading: () => const ContentStateSliver.loading(),
            error: (error, stackTrace) => ContentStateSliver.error(
              error: error,
              onRetry: () {
                ref.invalidate(comicHistoryProvider);
              },
            ),
            data: (comics) {
              if (comics.isEmpty) {
                return const ContentStateSliver.empty(
                  icon: CupertinoIcons.clock,
                  title: '暂无阅读历史',
                  message: '阅读过的漫画会显示在这里',
                );
              }

              return SliverPadding(
                padding: const EdgeInsets.only(bottom: 120),
                sliver: SliverGrid.builder(
                  itemCount: comics.length,
                  gridDelegate: PaneGrid.grid(
                    context,
                    childAspectRatio: 328 / 422.0,

                    mainAxisSpacing: 12,
                  ),
                  itemBuilder: (context, index) {
                    final item = comics[index];
                    return ComicCoverCard(
                      cover: item.comic.cover,
                      name: item.comic.name,
                      author: item.comic.author,
                      onTap: (heroTag) {
                        openComicDetails(
                          context,
                          heroTag: heroTag,
                          comicId: item.comic.pathWord,
                          cover: item.comic.cover,
                        );
                      },
                    );
                  },
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
