import 'package:flutter/material.dart';

import '../../../../config/icon_options.dart';
import '../../../../l10n/app_localizations.dart';

/// A horizontal scrollable icon picker with selection state.
class IconPicker extends StatelessWidget {
  const IconPicker({
    required this.selectedIndex,
    required this.onSelected,
    this.controller,
    super.key,
  });

  /// Index of the currently selected icon.
  final int selectedIndex;

  /// Callback invoked when an icon index is selected.
  final ValueChanged<int> onSelected;

  /// Optional scroll controller for external positioning.
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      spacing: 8,
      crossAxisAlignment: CrossAxisAlignment.start,

      children: [
        Text(l10n.typeIconSelectionLabel, style: textTheme.titleSmall),
        Text(
          l10n.typeIconSelectionHint,
          style: textTheme.bodySmall,
        ),
        SizedBox(
          height: 64,
          child: ListView.separated(
            controller: controller,
            scrollDirection: Axis.horizontal,
            primary: false,
            itemCount: IconOptions.materialIcons.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, index) => _IconPickerItem(
              icon: IconOptions.materialIcons[index],
              isSelected: selectedIndex == index,
              onTap: () => onSelected(index),
            ),
          ),
        ),
      ],
    );
  }
}

class _IconPickerItem extends StatelessWidget {
  const _IconPickerItem({
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  /// Icon data rendered by this picker item.
  final IconData icon;

  /// Whether this icon is currently selected.
  final bool isSelected;

  /// Tap handler to select this icon.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isSelected
                ? colorScheme.primaryContainer
                : colorScheme.surfaceContainerHighest,
            border: Border.all(
              color: isSelected
                  ? colorScheme.primary
                  : colorScheme.outlineVariant,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Icon(
            icon,
            color: isSelected ? colorScheme.onPrimaryContainer : null,
          ),
        ),
      ),
    );
  }
}
