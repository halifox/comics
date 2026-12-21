import 'package:comics/shared/presentation/widgets/pane_grid.dart';
import 'package:duo_kit/duo_kit.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

/// Lays out two regions of one page using the available viewport space.
class PageColumns extends HookWidget {
  const PageColumns({
    required this.leading,
    required this.buildBody,
    this.leadingFlex = 2,
    this.bodyFlex = 3,
    this.maxWidth = double.infinity,
    super.key,
  });

  final Widget leading;
  final Widget Function(BuildContext context, bool hasLeadingColumn) buildBody;
  final int leadingFlex;
  final int bodyFlex;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final bodyKey = useMemoized(GlobalKey.new);
    final division = FoldGeometry.of(context).division;
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: division == null ? maxWidth : double.infinity,
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final verticalFold = division?.axis == Axis.vertical;
            final split =
                verticalFold ||
                (division == null &&
                    constraints.maxWidth -
                            MediaQuery.paddingOf(context).horizontal >=
                        PaneGrid.widePageMinWidth);
            // Reparent the same scrollable when the viewport crosses a breakpoint.
            final body = Builder(
              key: bodyKey,
              builder: (context) => buildBody(context, split),
            );
            if (!split) return body;
            Widget columns(BuildContext context, Widget first, Widget second) {
              final rtl = Directionality.of(context) == TextDirection.rtl;
              return Row(
                children: [
                  Expanded(
                    flex: leadingFlex,
                    child: MediaQuery.removePadding(
                      context: context,
                      removeLeft: rtl,
                      removeRight: !rtl,
                      child: first,
                    ),
                  ),
                  Expanded(
                    flex: bodyFlex,
                    child: MediaQuery.removePadding(
                      context: context,
                      removeLeft: !rtl,
                      removeRight: rtl,
                      child: second,
                    ),
                  ),
                ],
              );
            }

            return verticalFold
                ? FoldSplitView(
                    first: leading,
                    second: body,
                    unfoldedBuilder: columns,
                  )
                : columns(context, leading, body);
          },
        ),
      ),
    );
  }
}
