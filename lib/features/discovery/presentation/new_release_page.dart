import 'package:comics/copy_manga/copy_manga.dart';
import 'package:comics/features/comic/presentation/comic_author_names.dart';
import 'package:comics/features/comic/presentation/comic_detail_page.dart';
import 'package:comics/features/discovery/presentation/home_feed_widgets.dart';
import 'package:comics/shared/presentation/hooks/glass_large_title_hook.dart';
import 'package:comics/shared/presentation/widgets/ambient_glow_background.dart';
import 'package:comics/shared/presentation/widgets/cupertino_paging_sliver_view.dart';
import 'package:comics/shared/presentation/widgets/page_toolbar_layout.dart';
import 'package:comics/shared/presentation/widgets/pane_grid.dart';
import 'package:flutter/cupertino.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:riverpod_paging_utils/riverpod_paging_utils.dart';

final newReleaseProvider = AsyncNotifierProvider(NewReleaseNotifier.new);

class NewReleaseNotifier extends AsyncNotifier<PagePagingData<HomeUpdateDto>>
    with PagePagingNotifierMixin<HomeUpdateDto> {
  static const pageSize = 18;

  @override
  Future<PagePagingData<HomeUpdateDto>> build() => fetch(page: 1);

  @override
  Future<PagePagingData<HomeUpdateDto>> fetch({required int page}) async {
    final offset = (page - 1) * pageSize;
    final result = await ref
        .read(comicsApiProvider)
        .newest(limit: pageSize, offset: offset);
    return PagePagingData(
      items: result.list,
      hasMore: offset + result.list.length < result.total,
      page: page,
    );
  }
}

class NewReleasePage extends HookConsumerWidget {
  const NewReleasePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final toolbar = PageToolbarLayout.of(context);
    final titleController = useGlassLargeTitleController();

    return GlassScaffold(
      statusBarStyle: GlassStatusBarStyle.auto,
      background: const AmbientGlowBackground(),
      appBar: GlassAppBar(
        toolbarHeight: toolbar.height,
        padding: toolbar.padding,
        title: Text(
          '全新上架',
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
      body: PaneScrollView(
        controller: titleController.scrollController,
        slivers: [
          PageLargeTitle(
            text: '全新上架',
            controller: titleController,
            padding: EdgeInsets.only(
              top: MediaQuery.paddingOf(context).top + 44 + toolbar.extraHeight,
              bottom: 8,
            ),
          ),
          CupertinoPagingSliverView(
            state: ref.watch(newReleaseProvider),
            onLoadNext: () => ref.read(newReleaseProvider.notifier).loadNext(),
            onRetry: () => ref.read(newReleaseProvider.notifier).forceRefresh(),
            contentBuilder: (data, widgetCount, endItemView) {
              if (data.items.isEmpty) {
                return const ContentStateSliver.empty(
                  icon: CupertinoIcons.sparkles,
                  title: '暂无新作',
                  message: '暂时没有新上架的漫画',
                );
              }

              return SliverPadding(
                padding: const EdgeInsets.only(top: 16, bottom: 32),
                sliver: SliverGrid.builder(
                  itemCount: widgetCount,
                  gridDelegate: PaneGrid.grid(
                    context,
                    mainAxisSpacing: 20,
                    childAspectRatio: .61,
                  ),
                  itemBuilder: (context, index) {
                    if (index == widgetCount - 1) {
                      return endItemView;
                    }

                    final entry = data.items[index];
                    final comic = entry.comic;
                    final authors = comicAuthorNames(authors: comic.authors);
                    return ComicCoverCard(
                      cover: comic.cover,
                      name: comic.name,
                      author: authors,
                      badge: entry.name.isEmpty ? null : entry.name,
                      onTap: (heroTag) {
                        if (comic.pathWord.isEmpty) return;
                        openComicDetails(
                          context,
                          heroTag: heroTag,
                          comicId: comic.pathWord,
                          cover: comic.cover,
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
