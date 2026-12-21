import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

class PageChoiceButton<T extends Object> extends StatelessWidget {
  const PageChoiceButton({
    required this.icon,
    required this.label,
    required this.options,
    required this.selected,
    required this.optionLabel,
    required this.onSelected,
    this.menuWidth = 200,
    this.optionIcon,
    super.key,
  }) : trigger = null;

  const PageChoiceButton.text({
    required this.trigger,
    required this.label,
    required this.options,
    required this.selected,
    required this.optionLabel,
    required this.onSelected,
    this.menuWidth = 200,
    this.optionIcon,
    super.key,
  }) : icon = null;

  final IconData? icon;
  final Widget? trigger;
  final String label;
  final List<T> options;
  final T selected;
  final String Function(T) optionLabel;
  final Widget Function(T)? optionIcon;
  final ValueChanged<T> onSelected;
  final double menuWidth;

  @override
  Widget build(BuildContext context) {
    const checkmark = Icon(CupertinoIcons.checkmark, size: 18);
    final trigger = this.trigger;
    if (defaultTargetPlatform == TargetPlatform.macOS) {
      // A modal route restores accessibility focus when it closes. The
      // inline menu's semantic overlay can invalidate the macOS AX tree.
      return GlassMorphTrigger(
        builder: (context, anchor) {
          Future<void> openMenu() async {
            final navigator = Navigator.of(context, rootNavigator: true);
            final value = await showGlassConfirmationDialog<T>(
              context: context,
              morphFrom: anchor,
              title: label,
              cancelLabel: '取消',
              showCancelButton: true,
              maxWidth: menuWidth,
              alignment: GlassMenuAlignment.topRight,
              actions: [
                for (final option in options)
                  GlassConfirmationDialogAction(
                    label: optionLabel(option),
                    icon: selected == option
                        ? checkmark
                        : optionIcon?.call(option),
                    onPressed: () => navigator.pop(option),
                  ),
              ],
            );
            if (context.mounted && value != null) onSelected(value);
          }

          if (trigger != null) {
            return CupertinoButton(
              padding: EdgeInsets.zero,
              minimumSize: const Size.square(44),
              onPressed: openMenu,
              child: trigger,
            );
          }
          return GlassIconButton(
            icon: Icon(icon),
            semanticLabel: label,
            onPressed: openMenu,
          );
        },
      );
    }

    final items = [
      for (final option in options)
        GlassMenuItem(
          title: optionLabel(option),
          icon: optionIcon?.call(option),
          isSelected: selected == option,
          trailing: selected == option ? checkmark : null,
          onTap: () => onSelected(option),
        ),
    ];
    const alignment = GlassMenuAlignment.topRight;
    return trigger == null
        ? GlassPullDownButton(
            icon: Icon(icon),
            semanticLabel: label,
            menuSemanticLabel: label,
            menuWidth: menuWidth,
            menuAlignment: alignment,
            items: items,
          )
        : GlassMenu(
            trigger: trigger,
            menuSemanticLabel: label,
            menuWidth: menuWidth,
            menuAlignment: alignment,
            items: items,
          );
  }
}
