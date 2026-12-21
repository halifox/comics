import 'package:comics/copy_manga/copy_manga.dart';
import 'package:comics/features/discovery/presentation/home_page.dart';
import 'package:comics/features/ranking/presentation/comic_ranking_period.dart';
import 'package:duo_kit/testing.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

void main() {
  const book = HomeComicDto(name: '精选作品', cover: 'https://example.invalid/1');
  const hot = HomeUpdateDto(
    comic: HomeComicDto(name: '热门作品', cover: 'https://example.invalid/2'),
  );
  const feed = HomeResultDto(
    recommended: HomeRecommendedSectionDto(
      list: [HomeRecommendedItemDto(comic: book)],
    ),
    hot: [hot, hot, hot],
    latest: [hot],
    rankDay: HomeRankSectionDto(list: [HomeRankItemDto(comic: book, sort: 1)]),
  );

  for (final pose in [
    FoldTestPose.duoInnerLandscape,
    FoldTestPose.duoInnerPortrait,
    FoldTestPose.duoHalfOpenedLandscape,
    FoldTestPose.duoCover,
    FoldTestPose.duoInnerSplitViewLeft,
  ]) {
    testWidgets('首页推荐布局 ${pose.name}', (tester) async {
      final data = pose.data;
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = data.size;
      addTearDown(tester.view.reset);
      ComicRankingPeriod? selected;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [homeProvider.overrideWith((ref) async => feed)],
          child: CupertinoApp(
            builder: (context, child) => MediaQuery(data: data, child: child!),
            home: HomePage(
              onRankingPeriodSelected: (period) => selected = period,
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      final cover = find.byKey(const PageStorageKey('home-featured-ads'));
      final featured = tester.getRect(cover);
      final heading = tester.getRect(find.text('热门更新'));
      if (pose == FoldTestPose.duoInnerLandscape ||
          pose == FoldTestPose.duoHalfOpenedLandscape) {
        expect(heading.left, greaterThan(featured.right));
        expect(featured.height, greaterThan(data.size.height * .8));
        if (pose == FoldTestPose.duoHalfOpenedLandscape) {
          final fold = data.displayFeatures.last.bounds;
          expect(featured.right, lessThanOrEqualTo(fold.left));
          expect(heading.left, greaterThanOrEqualTo(fold.right));
          expect(
            tester.getRect(find.text('全新上架')).left,
            greaterThan(fold.right),
          );
        }
        final scroll = tester.state<ScrollableState>(
          find
              .descendant(
                of: find.byKey(const PageStorageKey('home-scroll')),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        scroll.position.jumpTo(scroll.position.maxScrollExtent);
        await tester.pump();
        expect(tester.getRect(cover), featured);
        await tester.tap(find.text('月榜'));
        expect(selected, ComicRankingPeriod.month);
      } else {
        expect(heading.top, greaterThanOrEqualTo(featured.bottom));
        expect(
          find.byKey(const PageStorageKey('PageView-热门更新')),
          findsOneWidget,
        );
      }
      expect(tester.takeException(), isNull);
    });
  }
}
