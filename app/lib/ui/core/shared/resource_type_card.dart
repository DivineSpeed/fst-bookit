import 'package:flutter/material.dart';

import '../../../data/models/type/resource_type_model.dart';
import '../../../l10n/app_localizations.dart';
import 'left_border_container.dart';

/// Menu actions exposed by [ResourceTypeCard].
enum ResourceTypeCardMenuAction { edit, delete }

/// Widget to display a resource type in a card format
class ResourceTypeCard extends StatelessWidget {
  const ResourceTypeCard({
    required this.type,
    super.key,
    this.onTap,
    this.onEdit,
    this.onDelete,
  });

  /// Resource type data rendered by this card.
  final ResourceTypeModel type;

  /// Called when the main card body is tapped.
  final VoidCallback? onTap;

  /// Called when the edit action is selected from the menu.
  final VoidCallback? onEdit;

  /// Called when the delete action is selected from the menu.
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return LeftBorderContainer(
      child: Card(
        margin: EdgeInsets.zero,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.only(
              left: 16.0,
              top: 16.0,
              bottom: 16.0,
            ),
            child: Column(
              spacing: 16,
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.inversePrimary,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        IconData(
                          type.icon.codePoint,
                          fontFamily: type.icon.fontFamily,
                        ),
                        size: 40,
                      ),
                    ),
                    Row(
                      children: [
                        Chip(
                          label: Text(
                            l10n.typeCardFieldsCount(
                              type.customFields.length + 2,
                            ),
                          ),
                        ),
                        PopupMenuButton<ResourceTypeCardMenuAction>(
                          tooltip: l10n.typeCardActionsTooltip,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          itemBuilder: (context) => [
                            PopupMenuItem<ResourceTypeCardMenuAction>(
                              value: ResourceTypeCardMenuAction.edit,
                              child: Row(
                                spacing: 10,
                                children: [
                                  const Icon(Icons.edit_outlined, size: 18),
                                  Text(l10n.typeCardEditAction),
                                ],
                              ),
                            ),
                            PopupMenuItem<ResourceTypeCardMenuAction>(
                              value: ResourceTypeCardMenuAction.delete,
                              child: Row(
                                spacing: 10,
                                children: [
                                  Icon(
                                    Icons.delete_outline,
                                    size: 18,
                                    color: Theme.of(context).colorScheme.error,
                                  ),
                                  Text(
                                    l10n.typeCardDeleteAction,
                                    style: TextStyle(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.error,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          onSelected: (action) {
                            switch (action) {
                              case ResourceTypeCardMenuAction.edit:
                                onEdit?.call();
                                break;
                              case ResourceTypeCardMenuAction.delete:
                                onDelete?.call();
                                break;
                            }
                          },
                        ),
                      ],
                    ),
                  ],
                ),
                Text(type.name, style: Theme.of(context).textTheme.titleLarge),
                Text(
                  type.description,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
