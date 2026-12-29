import 'package:flutter/material.dart';

/// Confirmation dialog displayed before deleting a resource type.
class DeleteTypeConfirmationDialog extends StatelessWidget {
  const DeleteTypeConfirmationDialog({
    required this.title,
    required this.message,
    required this.cancelLabel,
    required this.confirmLabel,
    super.key,
  });

  final String title;
  final String message;
  final String cancelLabel;
  final String confirmLabel;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(cancelLabel),
        ),
        FilledButton.tonal(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(confirmLabel),
        ),
      ],
    );
  }
}

/// Dialog shown when deleting a type requires force due to related data.
class DeleteTypeRelatedDataDialog extends StatelessWidget {
  const DeleteTypeRelatedDataDialog({
    required this.title,
    required this.message,
    required this.keepLabel,
    required this.forceLabel,
    super.key,
  });

  final String title;
  final String message;
  final String keepLabel;
  final String forceLabel;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(keepLabel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(forceLabel),
        ),
      ],
    );
  }
}

/// Blocking progress dialog for destructive operations.
class BlockingProgressDialog extends StatelessWidget {
  const BlockingProgressDialog({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: AlertDialog(
        content: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Row(
            spacing: 12,
            children: [
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              Expanded(child: Text(message)),
            ],
          ),
        ),
      ),
    );
  }
}
