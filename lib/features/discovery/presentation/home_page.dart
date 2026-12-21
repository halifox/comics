import 'package:comics/copy_manga/copy_manga_api.dart';
import 'package:comics/features/catalog/presentation/comic_catalog_page.dart';
import 'package:comics/features/ranking/presentation/comic_ranking_period.dart';
import 'package:comics/shared/presentation/widgets/ambient_glow_background.dart';
import 'package:comics/shared/presentation/widgets/page_columns.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'home_featured_ads.dart';
import 'home_feed_widgets.dart';
import 'new_release_page.dart';

final homeProvider = FutureProvider(
  (ref) => ref.watch(comicsApiProvider).homeIndex2(),
);

class HomePage extends HookConsumerWidget {
  const HomePage({required this.onRankingPeriodSelected, super.key});

  final ValueChanged<ComicRankingPeriod> onRankingPeriodSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final home = ref.watch(homeProvider);
    final featuredIndex = useRef(0);

    Widget scroll(Widget sliver) => CustomScrollView(
      primary: false,
      key: const PageStorageKey('home-scroll'),
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      slivers: [sliver],
    );

    return GlassScaffold(
      edgeToEdge: true,
      contentAwareBrightness: true,
      statusBarStyle: GlassStatusBarStyle.auto,
      background: const AmbientGlowBackground(),
      topEdgeFade: false,
      bottomEdgeFade: true,
      bottomEdgeFadeExtent: 64,
      body: home.when(
        data: (data) {
          final featured = [
            for (final item in data.recommended.list) item.comic,
          ];

          Widget carousel({required bool standalone}) => HomeFeaturedAds(
            comics: featured,
            initialIndex: featuredIndex.value,
            onIndexChanged: (index) => featuredIndex.value = index,
            standalone: standalone,
          );

          Widget feed({required bool hasFeaturedColumn}) => scroll(
            HomeFeedContent(
              data: data,
              useShelves: hasFeaturedColumn,
              inlineFeatured: !hasFeaturedColumn && featured.isNotEmpty
                  ? carousel(standalone: false)
                  : null,
              onFinishedTap: () => Navigator.of(context).push<void>(
                CupertinoPageRoute<void>(
                  builder: (_) => const ComicCatalogPage(
                    title: '已完结',
                    initialScope: ComicCatalogScope.finished,
                    initialOrdering: ComicCatalogOrdering.updatedDescending,
                    showActions: false,
                  ),
                ),
              ),
              onNewReleaseTap: () => Navigator.of(context).push<void>(
                CupertinoPageRoute<void>(
                  builder: (_) => const NewReleasePage(),
                ),
              ),
              onRankingPeriodSelected: onRankingPeriodSelected,
            ),
          );

          if (featured.isEmpty) return feed(hasFeaturedColumn: false);
          return PageColumns(
            leading: carousel(standalone: true),
            buildBody: (_, split) => feed(hasFeaturedColumn: split),
          );
        },
        loading: () => scroll(const ContentStateSliver.loading()),
        error: (error, stackTrace) => scroll(
          ContentStateSliver.error(
            error: error,
            onRetry: () => ref.invalidate(homeProvider),
          ),
        ),
      ),
    );
  }
}
