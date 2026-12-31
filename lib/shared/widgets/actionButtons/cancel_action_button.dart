import 'dart:async';

import 'package:budgetiser/shared/widgets/dialogs/confirmation_dialog.dart';
import 'package:material_ui/material_ui.dart';

class CancelActionButton extends StatelessWidget {
  /// FloatingActionButton for canceling form or optional deleting the current form -> [isDeletion] required
  const CancelActionButton({
    super.key,
    this.isDeletion = false,
    this.deletionDescription,
    this.onSubmitCallback,
    this.onCancelCallback,
  }) : assert(
          isDeletion ? onSubmitCallback != null : true,
          'if isDeletion is true, onSubmitCallback needs to be set',
        );

  final bool isDeletion;
  final String? deletionDescription;
  final FutureOr<void> Function()? onSubmitCallback;
  final VoidCallback? onCancelCallback;

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton(
      heroTag: 'cancel',
      backgroundColor: Theme.of(context).colorScheme.errorContainer,
      mini: true,
      onPressed: () async {
        if (isDeletion) {
          final confirmed = await showDialog<bool>(
            context: context,
            barrierDismissible: false,
            builder: (BuildContext dialogContext) {
              return ConfirmationDialog(
                title: 'Attention',
                description: deletionDescription != null
                    ? deletionDescription!
                    : "Are you sure to delete this item? All connected Items will deleted, too. This action can't be undone!",
                onSubmitCallback: () async {
                  await onSubmitCallback!();
                  return true;
                },
              );
            },
          );
          if (confirmed == true &&
              context.mounted &&
              ModalRoute.of(context)?.isCurrent == true) {
            Navigator.of(context).pop();
          }
        } else {
          if (onCancelCallback != null) {
            onCancelCallback!();
          } else {
            Navigator.of(context).pop();
          }
        }
      },
      child: isDeletion
          ? const Icon(Icons.delete_outline, semanticLabel: 'delete')
          : const Icon(Icons.close, semanticLabel: 'cancel form'),
    );
  }
}
