import 'package:comics/features/library/data/library_database.dart';
import 'package:comics/features/library/presentation/comic_history_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

class _HistoryDatabase extends Fake implements LibraryDatabase {
  int clearCalls = 0;

  @override
  Stream<List<ComicLibraryItem>> watchReadingHistory() => Stream.value(const [
    ComicLibraryItem(
      comic: ComicMetadata(
        pathWord: 'sample',
        name: '测试漫画',
        cover: '',
        author: '测试作者',
      ),
      isFavorite: false,
    ),
  ]);

  @override
  Future<void> clearReadingHistory() async {
    clearCalls++;
  }
}

void main() {
  testWidgets('阅读历史只有在明确确认后才会清空', (tester) async {
    final database = _HistoryDatabase();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [libraryDatabaseProvider.overrideWithValue(database)],
        child: const CupertinoApp(home: ComicHistoryPage()),
      ),
    );
    await finishDialogTransition(tester);

    final clear = find.bySemanticsLabel('清空阅读历史');
    await tester.tap(clear);
    await finishDialogTransition(tester);
    expect(database.clearCalls, 0);
    expect(find.text('清空阅读历史？'), findsOneWidget);

    await tester.tap(find.text('取消'));
    await finishDialogTransition(tester);
    expect(database.clearCalls, 0);
    expect(find.text('测试漫画'), findsOneWidget);

    await tester.tap(clear);
    await finishDialogTransition(tester);
    await tester.tap(find.text('清空历史'));
    await finishDialogTransition(tester);
    expect(database.clearCalls, 1);
    expect(find.text('清空阅读历史？'), findsNothing);
  });
}

Future<void> finishDialogTransition(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}
