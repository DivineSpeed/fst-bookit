import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../core/shared/left_border_container.dart';

/// Step 2: Image picker with preview.
class ResourceImageSection extends StatelessWidget {
  const ResourceImageSection({
    required this.selectedImagePath,
    required this.onPickImage,
    required this.onRemoveImage,
    this.existingImageUrl,
    super.key,
  });

  final String? selectedImagePath;
  final String? existingImageUrl;
  final VoidCallback onPickImage;
  final VoidCallback onRemoveImage;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context)!;

    return LeftBorderContainer(
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              Text(l10n.resImageTitle, style: textTheme.titleSmall),
              Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: onPickImage,
                      icon: const Icon(Icons.photo_library),
                      label: Text(
                        selectedImagePath == null
                            ? l10n.resImageChoose
                            : l10n.resImageChange,
                      ),
                    ),
                  ),
                  if (selectedImagePath != null)
                    IconButton(
                      onPressed: onRemoveImage,
                      tooltip: 'Remove image',
                      icon: const Icon(Icons.delete_outline),
                    ),
                ],
              ),
              if (selectedImagePath != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.file(
                    File(selectedImagePath!),
                    height: 220,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
              if (selectedImagePath == null &&
                  existingImageUrl != null &&
                  existingImageUrl!.trim().isNotEmpty)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    existingImageUrl!,
                    height: 220,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      height: 220,
                      width: double.infinity,
                      color: Colors.grey.shade200,
                      alignment: Alignment.center,
                      child: const Icon(Icons.image_not_supported_outlined),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
