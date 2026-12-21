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

import 'comic_history_page.dart';

final favoriteComicsProvider = StreamProvider((ref) {
  return ref.watch(libraryDatabaseProvider).watchFavoriteComics();
});

class ComicLibraryPage extends HookConsumerWidget {
  const ComicLibraryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final toolbar = PageToolbarLayout.of(context);
    final titleController = useGlassLargeTitleController();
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
      header: GlassAppBar(
        toolbarHeight: toolbar.height,
        padding: toolbar.padding,
        title: const Text('书架'),
        centerTitle: false,
        largeTitleController: titleController,
        actions: [
          GlassIconButton(
            icon: const Icon(CupertinoIcons.clock),
            semanticLabel: '阅读历史',
            onPressed: () {
              Navigator.of(context).push(
                CupertinoPageRoute(builder: (_) => const ComicHistoryPage()),
              );
            },
          ),
        ],
      ),
      body: PaneScrollView(
        controller: titleController.scrollController,
        key: const PageStorageKey('library-scroll'),
        slivers: [
          PageLargeTitle(
            text: '书架',
            controller: titleController,
            padding: EdgeInsets.only(
              top: MediaQuery.paddingOf(context).top + 16,
              bottom: 8,
            ),
          ),
          ref
              .watch(favoriteComicsProvider)
              .when(
                loading: () => const ContentStateSliver.loading(),
                error: (error, stackTrace) => ContentStateSliver.error(
                  error: error,
                  onRetry: () {
                    ref.invalidate(favoriteComicsProvider);
                  },
                ),
                data: (comics) {
                  if (comics.isEmpty) {
                    return const ContentStateSliver.empty(
                      icon: CupertinoIcons.book,
                      title: '你的书架是空的',
                      message: '收藏的漫画会显示在这里',
                    );
                  }

                  return SliverPadding(
                    padding: EdgeInsets.only(
                      bottom: PaneGrid.usesDesktopSidebar(context) ? 24 : 120,
                    ),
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
