import 'package:comics/copy_manga/copy_manga.dart';
import 'package:comics/features/comic/presentation/comic_detail_page.dart';
import 'package:comics/features/discovery/presentation/home_feed_widgets.dart';
import 'package:comics/features/ranking/presentation/comic_ranking_page.dart';
import 'package:duo_kit/testing.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:visibility_detector/visibility_detector.dart';

class _RankingApi extends Fake implements CopyMangaApi {
  final audiences = <String>[];

  @override
  Future<RankPageResultDto> ranks({
    required int limit,
    required int offset,
    required int type,
    required String audienceType,
    required String dateType,
    int platform = 3,
  }) async {
    audiences.add(audienceType);
    return RankPageResultDto(
      total: 36,
      list: [
        for (var index = offset; index < offset + limit; index++)
          RankedComicDto(
            sort: index + 1,
            comic: ComicDto(
              name: '排名 ${index + 1}',
              pathWord: 'rank-${index + 1}',
              cover: 'https://example.invalid/cover',
            ),
          ),
      ],
    );
  }
}

Future<void> finishFrame(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  await tester.pump();
}

void main() {
  for (final desktop in [true, false]) {
    testWidgets('排行打开独立详情并保留列表位置（${desktop ? 'macOS' : 'Duo'}）', (
      tester,
    ) async {
      final detector = VisibilityDetectorController.instance;
      final previousInterval = detector.updateInterval;
      detector.updateInterval = Duration.zero;
      addTearDown(() => detector.updateInterval = previousInterval);
      if (desktop) {
        debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
      }
      final data = desktop
          ? const MediaQueryData(size: Size(1150, 740))
          : FoldTestPose.duoHalfOpenedLandscape.data;
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = data.size;
      addTearDown(tester.view.reset);
      final api = _RankingApi();
      var audience = ComicRankingAudience.male;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            comicsApiProvider.overrideWithValue(api),
            for (var index = 1; index <= 36; index++) ...[
              comicInfoProvider('rank-$index').overrideWith(
                (ref) async => ComicInfoResultDto(
                  comic: ComicInfoDto(name: '漫画详情 $index'),
                ),
              ),
              comicLibraryItemProvider(
                'rank-$index',
              ).overrideWith((ref) => Stream.value(null)),
              comicLatestProgressProvider(
                'rank-$index',
              ).overrideWith((ref) => Stream.value(null)),
            ],
          ],
          child: CupertinoApp(
            builder: (context, child) => MediaQuery(data: data, child: child!),
            home: StatefulBuilder(
              builder: (context, setState) => ComicRankingPage(
                audience: audience,
                onPeriodChanged: (_) {},
                onAudienceChanged: (value) => setState(() => audience = value),
              ),
            ),
          ),
        ),
      );
      await finishFrame(tester);
      final list = find.byType(CustomScrollView);
      final detail = find.byType(ComicDetailPage);
      expect(tester.getSize(list).width, data.size.width);
      expect(detail, findsNothing);
      if (!desktop) {
        final fold = data.displayFeatures.last.bounds;
        final covers = tester.widgetList<ComicCoverCard>(
          find.byType(ComicCoverCard),
        );
        final positions = covers
            .map((cover) => tester.getRect(find.byWidget(cover)))
            .toList();
        expect(positions.any((rect) => rect.right <= fold.left), isTrue);
        expect(positions.any((rect) => rect.left >= fold.right), isTrue);
        expect(
          positions.every(
            (rect) => rect.right <= fold.left || rect.left >= fold.right,
          ),
          isTrue,
        );
      }

      await tester.tap(find.text('女频'));
      await finishFrame(tester);
      expect(api.audiences.last, 'female');
      final scroll = tester.state<ScrollableState>(find.byType(Scrollable));
      scroll.position.jumpTo(470);
      await finishFrame(tester);
      final anchor = find.text('排名 9').hitTestable();
      expect(anchor, findsOneWidget);

      await tester.tap(anchor);
      await finishFrame(tester);
      expect(find.text('漫画详情 9'), findsOneWidget);
      expect(tester.getSize(detail), data.size);
      expect(anchor, findsNothing);
      expect(api.audiences.where((value) => value == 'male'), hasLength(1));

      await tester.binding.handlePopRoute();
      await finishFrame(tester);
      expect(detail, findsNothing);
      expect(tester.getSize(list).width, data.size.width);
      expect(anchor, findsOneWidget);
      expect(scroll.position.pixels, closeTo(470, 4));
      expect(tester.takeException(), isNull);
    });
  }
}
