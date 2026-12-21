import 'package:comics/shared/presentation/widgets/pane_grid.dart';
import 'package:duo_kit/duo_kit.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

class PageToolbarLayout {
  const PageToolbarLayout._(this.height, this.padding);

  factory PageToolbarLayout.of(BuildContext context) {
    final window = MediaQuery.sizeOf(context);
    final safe = MediaQuery.paddingOf(context);
    final hasVerticalStrip =
        GlassVerticalBar.maybeOf(context) != null ||
        FoldGeometry.of(context).strip != null;
    return PageToolbarLayout._(
      hasVerticalStrip ? 68 : standardHeight,
      EdgeInsets.symmetric(
        // GlassAppBar applies the system safe area before its own padding.
        horizontal: PaneGrid.gutter(safeWidth: window.width - safe.horizontal),
      ),
    );
  }

  static const standardHeight = 44.0;

  final double height;
  final EdgeInsets padding;

  double get extraHeight => height - standardHeight;
}

class PageLargeTitle extends StatelessWidget {
  const PageLargeTitle({
    required this.text,
    required this.controller,
    required this.padding,
    super.key,
  });

  final String text;
  final GlassLargeTitleController controller;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    // The title belongs to the page's horizontal header on Duo. The package
    // otherwise leaves an empty sliver for a pinned vertical-bar title.
    return GlassVerticalBar.disabled(
      child: GlassLargeTitle(
        text: text,
        controller: controller,
        padding: padding,
      ),
    );
  }
}
