import 'package:comics/copy_manga/copy_manga_api.dart';
import 'package:comics/copy_manga/copy_manga_dto.dart';
import 'package:comics/features/comic/presentation/comic_detail_page.dart';
import 'package:comics/features/comic/presentation/comic_author_names.dart';
import 'package:comics/features/discovery/presentation/home_feed_widgets.dart';
import 'package:comics/shared/presentation/hooks/glass_large_title_hook.dart';
import 'package:comics/shared/presentation/widgets/ambient_glow_background.dart';
import 'package:comics/shared/presentation/widgets/cupertino_paging_sliver_view.dart';
import 'package:comics/shared/presentation/widgets/page_choice_button.dart';
import 'package:comics/shared/presentation/widgets/page_toolbar_layout.dart';
import 'package:comics/shared/presentation/widgets/pane_grid.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:riverpod_paging_utils/riverpod_paging_utils.dart';

enum ComicSearchField {
  all(label: '全部', apiValue: ''),
  name(label: '作品名', apiValue: 'name'),
  author(label: '作者', apiValue: 'author'),
  local(label: '汉化组', apiValue: 'local');

  const ComicSearchField({required this.label, required this.apiValue});

  final String label;
  final String apiValue;
}

typedef ComicSearchQuery = ({String query, ComicSearchField field});

final comicSearchResultsProvider =
    AsyncNotifierProvider.family<
      ComicSearchResultsNotifier,
      PagePagingData<ComicDto>,
      ComicSearchQuery
    >(ComicSearchResultsNotifier.new);

class ComicSearchResultsNotifier extends AsyncNotifier<PagePagingData<ComicDto>>
    with PagePagingNotifierMixin<ComicDto> {
  ComicSearchResultsNotifier(this.query);

  static const pageSize = 18;
  final ComicSearchQuery query;

  @override
  Future<PagePagingData<ComicDto>> build() => fetch(page: 1);

  @override
  Future<PagePagingData<ComicDto>> fetch({required int page}) async {
    final offset = (page - 1) * pageSize;
    final result = await ref
        .read(comicsApiProvider)
        .search(
          limit: pageSize,
          offset: offset,
          query: query.query,
          queryType: query.field.apiValue,
        );
    return PagePagingData(
      items: result.list,
      hasMore: offset + result.list.length < result.total,
      page: page,
    );
  }
}

class SearchResultsPage extends HookConsumerWidget {
  const SearchResultsPage({required this.query, super.key});

  final String query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final toolbar = PageToolbarLayout.of(context);
    final queryType = useState(ComicSearchField.all);
    final titleController = useGlassLargeTitleController();
    final provider = comicSearchResultsProvider((
      query: query,
      field: queryType.value,
    ));

    return GlassScaffold(
      statusBarStyle: GlassStatusBarStyle.auto,
      background: const AmbientGlowBackground(),
      appBar: GlassAppBar(
        toolbarHeight: toolbar.height,
        padding: toolbar.padding,
        title: Text(
          query,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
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
        actions: [
          PageChoiceButton(
            icon: CupertinoIcons.line_horizontal_3_decrease,
            label: '筛选',
            menuWidth: 200,
            options: ComicSearchField.values,
            selected: queryType.value,
            optionLabel: (option) => option.label,
            onSelected: (option) => queryType.value = option,
          ),
        ],
      ),
      body: PaneScrollView(
        controller: titleController.scrollController,
        slivers: [
          PageLargeTitle(
            text: query,
            controller: titleController,
            padding: EdgeInsets.only(
              top: MediaQuery.paddingOf(context).top + 44 + toolbar.extraHeight,
              bottom: 8,
            ),
          ),
          CupertinoPagingSliverView(
            state: ref.watch(provider),
            onLoadNext: () => ref.read(provider.notifier).loadNext(),
            onRetry: () => ref.read(provider.notifier).forceRefresh(),
            contentBuilder: (data, widgetCount, endItemView) {
              if (data.items.isEmpty) {
                return ContentStateSliver.empty(
                  icon: CupertinoIcons.search,
                  title: '没有找到相关漫画',
                  message: '没有与“$query”匹配的结果',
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

                    final comic = data.items[index];
                    return ComicCoverCard(
                      cover: comic.cover,
                      name: comic.name,
                      author: comicAuthorNames(authors: comic.authors),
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
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
