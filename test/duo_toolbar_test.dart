import 'package:comics/copy_manga/copy_manga.dart';
import 'package:comics/features/search/presentation/search_results_page.dart';
import 'package:comics/shared/presentation/widgets/page_toolbar_layout.dart';
import 'package:duo_kit/testing.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

class _EmptySearchApi extends Fake implements CopyMangaApi {
  @override
  Future<ComicPageResultDto> search({
    required int limit,
    required int offset,
    required String query,
    required String queryType,
    int platform = 3,
  }) async => const ComicPageResultDto();
}

void main() {
  testWidgets('Duo 返回和筛选避开圆角和两侧系统栏', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final metrics = ValueNotifier(FoldTestPose.duoInnerLandscape.data);
    addTearDown(metrics.dispose);
    tester.view.physicalSize = metrics.value.size;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [comicsApiProvider.overrideWithValue(_EmptySearchApi())],
        child: CupertinoApp(
          builder: (context, child) => ValueListenableBuilder(
            valueListenable: metrics,
            builder: (_, data, _) => MediaQuery(
              data: data,
              child: GlassVerticalBar(
                data: GlassVerticalBar.resolve(
                  size: data.size,
                  viewPadding: data.viewPadding,
                  displayFeatures: data.displayFeatures,
                  platform: TargetPlatform.iOS,
                  textDirection: TextDirection.ltr,
                ),
                child: child!,
              ),
            ),
          ),
          home: const SearchResultsPage(query: '漫画'),
        ),
      ),
    );
    await tester.pump();

    for (final pose in [
      FoldTestPose.duoInnerLandscape,
      FoldTestPose.duoHalfOpenedLandscape,
      FoldTestPose.duoCoverLandscapeLeft,
      FoldTestPose.duoCoverWithOcclusions,
    ]) {
      final data = pose.data;
      tester.view.physicalSize = data.size;
      metrics.value = data;
      await tester.pumpAndSettle();
      final back = tester.getRect(find.byType(GlassIconButton));
      final filter = tester.getRect(find.byType(GlassPullDownButton));
      final title = tester.getRect(
        find.descendant(
          of: find.byType(PageLargeTitle),
          matching: find.text('漫画'),
        ),
      );

      expect(back.top - data.padding.top, greaterThanOrEqualTo(10));
      expect(back.left - data.padding.left, greaterThanOrEqualTo(16));
      expect(
        data.size.width - data.padding.right - filter.right,
        greaterThanOrEqualTo(16),
      );
      expect(back.center.dy, closeTo(filter.center.dy, .01));
      expect(title.top, greaterThanOrEqualTo(back.bottom));
    }
    expect(tester.takeException(), isNull);
  });
}
