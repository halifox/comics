import 'package:comics/features/discovery/presentation/home_feed_widgets.dart';
import 'package:comics/features/library/data/library_database.dart';
import 'package:comics/features/search/presentation/search_results_page.dart';
import 'package:comics/shared/presentation/widgets/ambient_glow_background.dart';
import 'package:comics/shared/presentation/widgets/page_toolbar_layout.dart';
import 'package:comics/shared/presentation/widgets/pane_grid.dart';
import 'package:flutter/cupertino.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

final searchHistoryProvider = StreamProvider((ref) {
  return ref.watch(libraryDatabaseProvider).watchSearchHistory();
});

class SearchHistoryPage extends ConsumerWidget {
  const SearchHistoryPage({
    required this.titleController,
    required this.onDismiss,
    super.key,
  });

  final GlassLargeTitleController titleController;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        onDismiss();
      },
      child: GlassScaffold(
        edgeToEdge: true,
        contentAwareBrightness: true,
        statusBarStyle: GlassStatusBarStyle.auto,
        background: const AmbientGlowBackground(),
        topEdgeFade: true,
        bottomEdgeFade: true,
        topEdgeFadeExtent: 64,
        bottomEdgeFadeExtent: 64,
        headerScrollController: titleController.scrollController,
        body: PaneScrollView(
          controller: titleController.scrollController,
          slivers: [
            PageLargeTitle(
              text: '最近搜索',
              controller: titleController,
              padding: EdgeInsets.only(
                top:
                    MediaQuery.paddingOf(context).top +
                    (GlassVerticalBar.maybeOf(context) != null ? 74 : 16),
                bottom: 8,
              ),
            ),

            ref
                .watch(searchHistoryProvider)
                .when(
                  data: (data) {
                    if (data.isEmpty) {
                      return const ContentStateSliver.empty(
                        icon: CupertinoIcons.search,
                        title: '暂无最近搜索',
                        message: '你的最近搜索记录会显示在这里。',
                      );
                    }
                    final recent = data.reversed.toList(growable: false);
                    return SliverPadding(
                      padding: EdgeInsets.only(
                        top: 16,
                        bottom:
                            MediaQuery.paddingOf(context).bottom +
                            (PaneGrid.usesDesktopSidebar(context) ? 24 : 96),
                      ),
                      sliver: SliverGrid.builder(
                        gridDelegate: PaneGrid.grid(
                          context,
                          mainAxisSpacing: 12,
                          maxCrossAxisExtent: 360,
                          mainAxisExtent: 48,
                        ),
                        itemCount: recent.length,
                        itemBuilder: (context, index) {
                          final query = recent[index];
                          return Row(
                            spacing: 6,
                            children: [
                              Expanded(
                                child: GlassButton.custom(
                                  label: query,
                                  height: 44,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                    child: Text(
                                      query,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  onTap: () {
                                    ref
                                        .read(libraryDatabaseProvider)
                                        .recordSearch(query: query);
                                    Navigator.of(context).push<void>(
                                      CupertinoPageRoute<void>(
                                        builder: (_) =>
                                            SearchResultsPage(query: query),
                                      ),
                                    );
                                  },
                                ),
                              ),
                              GlassIconButton(
                                icon: const Icon(CupertinoIcons.trash),
                                semanticLabel: '删除搜索记录',
                                onPressed: () => ref
                                    .read(libraryDatabaseProvider)
                                    .removeSearch(query: query),
                              ),
                            ],
                          );
                        },
                      ),
                    );
                  },
                  loading: () => const ContentStateSliver.loading(),
                  error: (error, stackTrace) => ContentStateSliver.error(
                    error: error,
                    onRetry: () {
                      ref.invalidate(searchHistoryProvider);
                    },
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
