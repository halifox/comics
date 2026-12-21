import 'dart:math' as math;

import 'package:duo_kit/duo_kit.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

abstract final class PaneGrid {
  static const columnSpacing = 12.0;
  static const maxContentWidth = 1440.0;
  static const desktopSidebarWidth = 208.0;
  static const widePageMinWidth = 720.0;

  static bool isDesktop(BuildContext context) =>
      switch (defaultTargetPlatform) {
        TargetPlatform.macOS ||
        TargetPlatform.windows ||
        TargetPlatform.linux => true,
        _ => false,
      };

  static bool usesDesktopSidebar(BuildContext context) =>
      isDesktop(context) &&
      MediaQuery.sizeOf(context).width >=
          desktopSidebarWidth + widePageMinWidth;

  static SliverGridDelegate grid(
    BuildContext context, {
    double childAspectRatio = 1,
    required double mainAxisSpacing,
    double maxCrossAxisExtent = 230,
    double? mainAxisExtent,
  }) {
    final geometry = FoldGeometry.of(context);
    final division = geometry.division;
    return _PaneGridDelegate(
      childAspectRatio: childAspectRatio,
      mainAxisSpacing: mainAxisSpacing,
      maxCrossAxisExtent: maxCrossAxisExtent,
      mainAxisExtent: mainAxisExtent,
      fold: division?.axis == Axis.vertical
          ? division!.bounds.shift(
              Offset(
                -insets(
                  context,
                  width: geometry.size.width,
                  maxContentWidth: maxContentWidth,
                ).left,
                0,
              ),
            )
          : null,
    );
  }

  static double gutter({required double safeWidth}) =>
      safeWidth >= 600 ? 24 : 16;

  static EdgeInsets insets(
    BuildContext context, {
    required double width,
    double maxContentWidth = double.infinity,
  }) {
    final safe = MediaQuery.paddingOf(context);
    final safeWidth = width - safe.horizontal;
    final gutterWidth = gutter(safeWidth: safeWidth);
    final centeredMargin = (safeWidth - maxContentWidth) / 2;
    final margin = centeredMargin > gutterWidth ? centeredMargin : gutterWidth;
    return EdgeInsets.only(
      left: safe.left + margin,
      right: safe.right + margin,
    );
  }
}

class PanePadding extends StatelessWidget {
  const PanePadding({
    required this.child,
    this.top = 0,
    this.bottom = 0,
    this.maxContentWidth = double.infinity,
    super.key,
  });

  final Widget child;
  final double top;
  final double bottom;
  final double maxContentWidth;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => Padding(
      padding: PaneGrid.insets(
        context,
        width: constraints.maxWidth,
        maxContentWidth: maxContentWidth,
      ).copyWith(top: top, bottom: bottom),
      child: child,
    ),
  );
}

class PaneScrollView extends StatelessWidget {
  const PaneScrollView({
    required this.controller,
    required this.slivers,
    this.maxContentWidth = PaneGrid.maxContentWidth,
    super.key,
  });

  final ScrollController controller;
  final List<Widget> slivers;
  final double maxContentWidth;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      controller: controller,
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      slivers: [
        SliverLayoutBuilder(
          builder: (context, constraints) => SliverPadding(
            padding: PaneGrid.insets(
              context,
              width: constraints.crossAxisExtent,
              maxContentWidth: maxContentWidth,
            ),
            sliver: SliverMainAxisGroup(slivers: slivers),
          ),
        ),
      ],
    );
  }
}

class _PaneGridDelegate extends SliverGridDelegateWithMaxCrossAxisExtent {
  const _PaneGridDelegate({
    required super.childAspectRatio,
    required super.mainAxisSpacing,
    required super.maxCrossAxisExtent,
    super.mainAxisExtent,
    required this.fold,
  }) : super(crossAxisSpacing: PaneGrid.columnSpacing);

  final Rect? fold;

  @override
  SliverGridLayout getLayout(SliverConstraints constraints) {
    final seam = fold;
    final width = constraints.crossAxisExtent;
    if (seam == null ||
        seam.left <= crossAxisSpacing ||
        seam.right >= width - crossAxisSpacing) {
      return super.getLayout(constraints);
    }
    final leftWidth = seam.left - crossAxisSpacing / 2;
    final rightWidth = width - seam.right - crossAxisSpacing / 2;
    int count(double width) =>
        (width / (maxCrossAxisExtent + crossAxisSpacing)).ceil();

    final leftCount = count(leftWidth);
    final rightCount = count(rightWidth);
    final tileWidth = math.min(
      (leftWidth + crossAxisSpacing) / leftCount - crossAxisSpacing,
      (rightWidth + crossAxisSpacing) / rightCount - crossAxisSpacing,
    );
    final stride = tileWidth + crossAxisSpacing;
    Iterable<double> columns(double start, double space, int count) sync* {
      final margin = (space - count * stride + crossAxisSpacing) / 2;
      for (var column = 0; column < count; column++) {
        yield start + margin + column * stride;
      }
    }

    return _FoldGridLayout(
      offsets: [
        ...columns(0, leftWidth, leftCount),
        ...columns(seam.right + crossAxisSpacing / 2, rightWidth, rightCount),
      ],
      width: width,
      tileWidth: tileWidth,
      tileHeight: mainAxisExtent ?? tileWidth / childAspectRatio,
      rowSpacing: mainAxisSpacing,
      reversed: axisDirectionIsReversed(constraints.crossAxisDirection),
    );
  }

  @override
  bool shouldRelayout(covariant _PaneGridDelegate oldDelegate) =>
      fold != oldDelegate.fold || super.shouldRelayout(oldDelegate);
}

class _FoldGridLayout extends SliverGridRegularTileLayout {
  _FoldGridLayout({
    required this.offsets,
    required this.width,
    required double tileWidth,
    required double tileHeight,
    required double rowSpacing,
    required bool reversed,
  }) : super(
         crossAxisCount: offsets.length,
         mainAxisStride: tileHeight + rowSpacing,
         crossAxisStride: 0,
         childMainAxisExtent: tileHeight,
         childCrossAxisExtent: tileWidth,
         reverseCrossAxis: reversed,
       );

  final List<double> offsets;
  final double width;

  @override
  SliverGridGeometry getGeometryForChildIndex(int index) {
    final column = index % crossAxisCount;
    final offset =
        offsets[reverseCrossAxis ? crossAxisCount - 1 - column : column];
    return SliverGridGeometry(
      scrollOffset: (index ~/ crossAxisCount) * mainAxisStride,
      crossAxisOffset: reverseCrossAxis
          ? width - offset - childCrossAxisExtent
          : offset,
      mainAxisExtent: childMainAxisExtent,
      crossAxisExtent: childCrossAxisExtent,
    );
  }
}
