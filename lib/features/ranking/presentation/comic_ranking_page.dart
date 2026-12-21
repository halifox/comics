import 'package:comics/copy_manga/copy_manga_api.dart';
import 'package:comics/copy_manga/copy_manga_dto.dart';
import 'package:comics/features/comic/presentation/comic_detail_page.dart';
import 'package:comics/features/comic/presentation/comic_author_names.dart';
import 'package:comics/features/discovery/presentation/home_feed_widgets.dart';
import 'package:comics/features/ranking/presentation/comic_ranking_period.dart';
import 'package:comics/shared/presentation/hooks/glass_large_title_hook.dart';
import 'package:comics/shared/presentation/widgets/ambient_glow_background.dart';
import 'package:comics/shared/presentation/widgets/cupertino_paging_sliver_view.dart';
import 'package:comics/shared/presentation/widgets/page_choice_button.dart';
import 'package:comics/shared/presentation/widgets/page_toolbar_layout.dart';
import 'package:comics/shared/presentation/widgets/pane_grid.dart';
import 'package:flutter/cupertino.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:riverpod_paging_utils/riverpod_paging_utils.dart';

enum ComicRankingAudience {
  male(label: '男频', apiValue: 'male'),
  female(label: '女频', apiValue: 'female');

  const ComicRankingAudience({required this.label, required this.apiValue});

  final String label;
  final String apiValue;
}

typedef ComicRankingFilter = ({
  ComicRankingAudience audience,
  ComicRankingPeriod period,
});

final rankingProvider =
    AsyncNotifierProvider.family<
      ComicRankingNotifier,
      PagePagingData<RankedComicDto>,
      ComicRankingFilter
    >(ComicRankingNotifier.new);

class ComicRankingNotifier extends AsyncNotifier<PagePagingData<RankedComicDto>>
    with PagePagingNotifierMixin<RankedComicDto> {
  ComicRankingNotifier(this.filter);

  static const pageSize = 18;
  final ComicRankingFilter filter;

  @override
  Future<PagePagingData<RankedComicDto>> build() => fetch(page: 1);

  @override
  Future<PagePagingData<RankedComicDto>> fetch({required int page}) async {
    final offset = (page - 1) * pageSize;
    final result = await ref
        .read(comicsApiProvider)
        .ranks(
          limit: pageSize,
          offset: offset,
          type: 1,
          audienceType: filter.audience.apiValue,
          dateType: filter.period.apiValue,
        );
    return PagePagingData(
      items: result.list,
      hasMore: offset + result.list.length < result.total,
      page: page,
    );
  }
}

class ComicRankingPage extends HookConsumerWidget {
  const ComicRankingPage({
    required this.onPeriodChanged,
    required this.onAudienceChanged,
    this.audience = ComicRankingAudience.male,
    this.initialPeriod = ComicRankingPeriod.day,
    this.scrollResetToken = 0,
    super.key,
  });

  final ComicRankingPeriod initialPeriod;
  final ComicRankingAudience audience;
  final int scrollResetToken;
  final ValueChanged<ComicRankingPeriod> onPeriodChanged;
  final ValueChanged<ComicRankingAudience> onAudienceChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final toolbar = PageToolbarLayout.of(context);
    final period = initialPeriod;
    final title = '排行 · ${period.label}';
    final provider = rankingProvider((audience: audience, period: period));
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
        title: Text(title),
        centerTitle: false,
        largeTitleController: titleController,
        actions: [
          PageChoiceButton(
            icon: CupertinoIcons.calendar,
            label: '榜单周期',
            menuWidth: 220,
            options: ComicRankingPeriod.values,
            selected: period,
            optionLabel: (option) => option.label,
            onSelected: (option) => onPeriodChanged(option),
          ),
        ],
      ),

      body: PaneScrollView(
        controller: titleController.scrollController,
        key: PageStorageKey('ranking-scroll-$scrollResetToken'),
        slivers: [
          PageLargeTitle(
            text: title,
            controller: titleController,
            padding: EdgeInsets.only(
              top: MediaQuery.paddingOf(context).top + 16,
              bottom: 8,
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 320),
                  child: GlassSegmentedControl(
                    segments: [
                      for (final option in ComicRankingAudience.values)
                        GlassSegment(label: option.label),
                    ],
                    selectedIndex: audience.index,
                    onSegmentSelected: (index) {
                      if (index != audience.index) {
                        onAudienceChanged(ComicRankingAudience.values[index]);
                      }
                    },
                  ),
                ),
              ),
            ),
          ),
          CupertinoPagingSliverView(
            state: ref.watch(provider),
            onLoadNext: () => ref.read(provider.notifier).loadNext(),
            onRetry: () => ref.read(provider.notifier).forceRefresh(),
            contentBuilder: (data, widgetCount, endItemView) {
              if (data.items.isEmpty) {
                return const ContentStateSliver.empty(
                  icon: CupertinoIcons.chart_bar,
                  title: '暂无排行',
                  message: '这个榜单暂时没有可显示的作品',
                );
              }

              return SliverPadding(
                padding: EdgeInsets.only(
                  bottom: PaneGrid.usesDesktopSidebar(context) ? 24 : 120,
                ),
                sliver: SliverGrid.builder(
                  itemCount: widgetCount,
                  itemBuilder: (context, index) {
                    if (index == widgetCount - 1) {
                      return endItemView;
                    }

                    final item = data.items[index];
                    final comic = item.comic;
                    return ComicCoverCard(
                      cover: comic.cover,
                      name: comic.name,
                      author: comicAuthorNames(authors: comic.authors),
                      badge: '#${item.sort}',
                      onTap: (heroTag) {
                        openComicDetails(
                          context,
                          heroTag: heroTag,
                          comicId: comic.pathWord,
                          cover: comic.cover,
                        );
                      },
                    );
                  },
                  gridDelegate: PaneGrid.grid(
                    context,
                    childAspectRatio: 328 / 422.0,

                    mainAxisSpacing: 12,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
