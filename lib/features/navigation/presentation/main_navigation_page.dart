import 'package:comics/features/discovery/presentation/home_page.dart';
import 'package:comics/features/library/data/library_database.dart';
import 'package:comics/features/library/presentation/comic_library_page.dart';
import 'package:comics/features/ranking/presentation/comic_ranking_period.dart';
import 'package:comics/features/ranking/presentation/comic_ranking_page.dart';
import 'package:comics/features/search/presentation/search_category_page.dart';
import 'package:comics/features/search/presentation/search_history_page.dart';
import 'package:comics/features/search/presentation/search_results_page.dart';
import 'package:comics/shared/presentation/hooks/glass_large_title_hook.dart';
import 'package:comics/shared/presentation/widgets/pane_grid.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

class MainNavigationPage extends HookConsumerWidget {
  const MainNavigationPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedIndex = useState(0);
    final lastContentIndex = useState(0);
    final rankingPeriod = useState(ComicRankingPeriod.day);
    final rankingAudience = useState(ComicRankingAudience.male);
    final rankingScrollResetToken = useState(0);
    final searchController = useTextEditingController();
    final searchTitleController = useGlassLargeTitleController();
    final searchFocus = useFocusNode();
    final usesVerticalBar = GlassVerticalBar.maybeOf(context) != null;
    final usesSidebar =
        !usesVerticalBar && PaneGrid.usesDesktopSidebar(context);
    final searchActive = selectedIndex.value == 4 || selectedIndex.value == 5;

    void selectTab(int index) {
      searchFocus.unfocus();
      selectedIndex.value = index;
      lastContentIndex.value = index;
    }

    void closeSearch() {
      FocusManager.instance.primaryFocus?.unfocus();
      selectedIndex.value = lastContentIndex.value;
    }

    void submitSearch(String value) {
      final query = value.trim();
      if (query.isEmpty) return;
      ref.read(libraryDatabaseProvider).recordSearch(query: query);
      FocusManager.instance.primaryFocus?.unfocus();
      Navigator.of(context).push(
        CupertinoPageRoute(builder: (_) => SearchResultsPage(query: query)),
      );
    }

    useEffect(() {
      void showSearchHistory() {
        final isInSearch = selectedIndex.value >= 4;
        if (searchFocus.hasFocus && (usesSidebar || isInSearch)) {
          selectedIndex.value = 5;
        } else if (!usesSidebar && selectedIndex.value == 5) {
          selectedIndex.value = 4;
        }
      }

      searchFocus.addListener(showSearchHistory);
      return () => searchFocus.removeListener(showSearchHistory);
    }, [searchFocus, usesSidebar]);

    final content = Stack(
      fit: StackFit.expand,
      children: [
        switch (selectedIndex.value) {
          0 => HomePage(
            onRankingPeriodSelected: (period) {
              rankingScrollResetToken.value++;
              rankingPeriod.value = period;
              selectedIndex.value = 1;
              lastContentIndex.value = 1;
            },
          ),
          1 => ComicRankingPage(
            initialPeriod: rankingPeriod.value,
            audience: rankingAudience.value,
            scrollResetToken: rankingScrollResetToken.value,
            onAudienceChanged: (audience) {
              rankingAudience.value = audience;
              rankingScrollResetToken.value++;
            },
            onPeriodChanged: (period) {
              if (rankingPeriod.value == period) return;
              rankingPeriod.value = period;
              rankingScrollResetToken.value++;
            },
          ),
          2 => const ComicLibraryPage(),
          4 => SearchCategoryPage(
            titleController: searchTitleController,
            onDismiss: closeSearch,
          ),
          5 => SearchHistoryPage(
            titleController: searchTitleController,
            onDismiss: closeSearch,
          ),
          _ => const SizedBox.shrink(),
        },
        if (!usesSidebar)
          Positioned(
            top: usesVerticalBar ? 0 : null,
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              top: false,
              left: !usesVerticalBar,
              right: !usesVerticalBar,
              bottom: !usesVerticalBar,
              child: LayoutBuilder(
                builder: (context, constraints) => GlassTabBar.searchable(
                  selectedIndex: lastContentIndex.value,
                  isSearchActive: searchActive,
                  onTabSelected: selectTab,
                  searchConfig: GlassSearchBarConfig(
                    controller: searchController,
                    focusNode: searchFocus,
                    hintText: '搜索漫画',
                    autoFocusOnExpand: false,
                    showsCancelButton: true,
                    textInputAction: TextInputAction.search,
                    onSubmitted: submitSearch,
                    onSearchToggle: (active) {
                      if (active) {
                        if (selectedIndex.value < 3) {
                          lastContentIndex.value = selectedIndex.value;
                        }
                        selectedIndex.value = 4;
                      } else {
                        selectedIndex.value = lastContentIndex.value;
                      }
                    },
                  ),
                  barHeight: 64,
                  searchBarHeight: 52,
                  verticalPadding: 12,
                  horizontalPadding: PaneGrid.gutter(
                    safeWidth: constraints.maxWidth,
                  ),
                  indicatorColor: CupertinoTheme.of(
                    context,
                  ).primaryColor.withValues(alpha: .18),
                  interactionGlowColor: CupertinoTheme.of(context).primaryColor,
                  selectedIconColor: CupertinoColors.label.resolveFrom(context),
                  unselectedIconColor: CupertinoColors.label.resolveFrom(
                    context,
                  ),
                  tabs: [
                    for (final (icon, activeIcon, label) in _destinations)
                      GlassTab(
                        icon: Icon(icon),
                        activeIcon: Icon(activeIcon),
                        label: label,
                        glowColor: CupertinoTheme.of(context).primaryColor,
                      ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );

    // Keep the content in the same slot while the sidebar appears or hides.
    return Row(
      children: [
        if (usesSidebar)
          _DesktopSidebar(
            selectedIndex: selectedIndex.value,
            searchController: searchController,
            searchFocus: searchFocus,
            onSelect: selectTab,
            onBrowse: () {
              searchFocus.unfocus();
              selectedIndex.value = 4;
            },
            onSubmit: submitSearch,
          )
        else
          const SizedBox.shrink(),
        Expanded(child: content),
      ],
    );
  }
}

const _destinations = [
  (CupertinoIcons.house, CupertinoIcons.house_fill, '首页'),
  (CupertinoIcons.chart_bar, CupertinoIcons.chart_bar_fill, '排行'),
  (CupertinoIcons.book, CupertinoIcons.book_fill, '书架'),
];

class _DesktopSidebar extends StatelessWidget {
  const _DesktopSidebar({
    required this.selectedIndex,
    required this.searchController,
    required this.searchFocus,
    required this.onSelect,
    required this.onBrowse,
    required this.onSubmit,
  });

  final int selectedIndex;
  final TextEditingController searchController;
  final FocusNode searchFocus;
  final ValueChanged<int> onSelect;
  final VoidCallback onBrowse;
  final ValueChanged<String> onSubmit;

  @override
  Widget build(BuildContext context) {
    final accent = CupertinoTheme.of(context).primaryColor;
    return SizedBox(
      width: PaneGrid.desktopSidebarWidth,
      child: ColoredBox(
        color: CupertinoColors.secondarySystemBackground.resolveFrom(context),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
            children: [
              GlassSearchBar(
                controller: searchController,
                focusNode: searchFocus,
                placeholder: '搜索漫画',
                onSubmitted: onSubmit,
              ),
              const SizedBox(height: 12),
              for (final (index, (icon, activeIcon, label))
                  in _destinations.indexed)
                _destination(
                  icon: index == selectedIndex ? activeIcon : icon,
                  label: label,
                  selected: index == selectedIndex,
                  accent: accent,
                  onTap: () => onSelect(index),
                ),
              _destination(
                icon: CupertinoIcons.square_grid_2x2,
                label: '分类',
                selected: selectedIndex == 4,
                accent: accent,
                onTap: onBrowse,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _destination({
    required IconData icon,
    required String label,
    required bool selected,
    required Color accent,
    required VoidCallback onTap,
  }) => GlassButton.custom(
    label: label,
    onTap: onTap,
    height: 42,
    isSelected: selected,
    shape: const LiquidRoundedSuperellipse(borderRadius: 10),
    surfaceStyle: GlassSurfaceStyle.glass,
    useOwnLayer: true,
    tintColor: selected ? accent : null,
    alignment: AlignmentDirectional.centerStart,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          Icon(icon, size: 18),
          const SizedBox(width: 10),
          Text(label),
        ],
      ),
    ),
  );
}
