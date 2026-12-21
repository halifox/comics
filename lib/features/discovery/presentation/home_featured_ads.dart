import 'package:cached_network_image/cached_network_image.dart';
import 'package:comics/copy_manga/copy_manga_dto.dart';
import 'package:comics/features/comic/presentation/comic_author_names.dart';
import 'package:comics/features/comic/presentation/comic_detail_page.dart';
import 'package:comics/shared/presentation/theme/app_theme.dart';
import 'package:comics/shared/presentation/widgets/cached_image_feedback.dart';
import 'package:comics/shared/presentation/widgets/pane_grid.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

class HomeFeaturedAds extends HookWidget {
  const HomeFeaturedAds({
    required this.comics,
    required this.initialIndex,
    required this.onIndexChanged,
    this.standalone = false,
    super.key,
  });

  final List<HomeComicDto> comics;
  final int initialIndex;
  final ValueChanged<int> onIndexChanged;
  final bool standalone;

  @override
  Widget build(BuildContext context) {
    final start = initialIndex.clamp(0, comics.length - 1);
    final pageController = usePageController(
      initialPage: start,
      keepPage: false,
    );
    final selectedIndex = useState(start);
    final heroTags = useMemoized(
      () => List.generate(comics.length, (index) => Object()),
      [comics],
    );
    final captionInsets = standalone
        ? const EdgeInsets.symmetric(horizontal: 24)
        : PaneGrid.insets(context, width: MediaQuery.sizeOf(context).width);
    final carousel = ClipRRect(
      borderRadius: BorderRadius.circular(standalone ? 28 : 0),
      child: Stack(
        fit: StackFit.expand,
        children: [
          PageView.builder(
            key: const PageStorageKey('home-featured-ads'),
            controller: pageController,
            itemCount: comics.length,
            onPageChanged: (index) {
              selectedIndex.value = index;
              onIndexChanged(index);
            },
            itemBuilder: (context, index) {
              final comic = comics[index];
              final comicName = comic.name;
              final comicId = comic.pathWord;
              final authors = comicAuthorNames(authors: comic.authors);

              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: comicId.isEmpty
                    ? null
                    : () => openComicDetails(
                        context,
                        comicId: comicId,
                        cover: comic.cover,
                        heroTag: heroTags[index],
                      ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Hero(
                      tag: heroTags[index],
                      child: CachedNetworkImage(
                        imageUrl: comic.cover,
                        fit: BoxFit.cover,
                        progressIndicatorBuilder: buildCachedImageLoading,
                        errorWidget: buildCachedImageError,
                      ),
                    ),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: [0, .12, .52, 1],
                          colors: [
                            Color(0x12000000),
                            Color(0x00000000),
                            Color(0x00000000),
                            Color(0xDB000000),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: comics.length > 1 ? 62 : 28,
                      child: Padding(
                        padding: captionInsets,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              '编辑精选',
                              style: TextStyle(
                                color: CupertinoColors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.2,
                              ),
                            ),
                            if (comicName.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(
                                comicName,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: CupertinoColors.white,
                                  fontSize: standalone ? 34 : 30,
                                  fontWeight: FontWeight.w800,
                                  height: 1.08,
                                ),
                              ),
                            ],
                            if (authors.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(
                                authors,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: CupertinoColors.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w500,
                                  height: 1.3,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          if (comics.length > 1)
            Positioned(
              left: 0,
              right: 0,
              bottom: 12,
              child: Padding(
                padding: captionInsets,
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: GlassPageControl(
                      count: comics.length,
                      currentPage: selectedIndex.value,
                      height: 36,
                      activeColor: CupertinoColors.white,
                      inactiveColor: const Color(0x80FFFFFF),
                      useOwnLayer: true,
                      semanticLabel: '编辑精选',
                      onPageChanged: (page) => pageController.animateToPage(
                        page,
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeOutCubic,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );

    return standalone
        ? ColoredBox(
            color: AppTheme.paper.resolveFrom(context),
            child: SafeArea(
              minimum: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: carousel,
            ),
          )
        : SizedBox(
            height: MediaQuery.sizeOf(context).height * .56,
            child: carousel,
          );
  }
}
