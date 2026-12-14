import 'package:flutter/material.dart';

import 'appear_surface.dart';
import '../engine/store_offer.dart';
import '../theme/app_constants.dart';
import '../theme/app_theme.dart';
import 'action_toast.dart';

/// Asks whether [offer] should become a store. Yes opens a dialog whose name
/// can be edited. Save passes that name to [onSave].
void promptForStoreOffer({
  required BuildContext context,
  required StoreOffer offer,
  required void Function(String storeName) onSave,
}) {
  ActionToast.show(
    context,
    'Item added',
    () async {
      final typed = await showStoreNameDialog(context, offer.name);
      if (typed == null || !context.mounted) return;
      onSave(typed);
    },
    actionLabel: 'Yes',
    detail: 'Add ${offer.name} as a store',
    duration: storeOfferToastDuration,
    dismissDirection: DismissDirection.down,
  );
}

Future<String?> showStoreNameDialog(BuildContext context, String initial) {
  return showDialog<String>(
    context: context,
    animationStyle: sheetMotion,
    builder: (context) => _StoreNameDialog(initial: initial),
  );
}

class _StoreNameDialog extends StatefulWidget {
  final String initial;

  const _StoreNameDialog({required this.initial});

  @override
  State<_StoreNameDialog> createState() => _StoreNameDialogState();
}

class _StoreNameDialogState extends State<_StoreNameDialog> {
  late final TextEditingController _controller = TextEditingController(text: widget.initial);
  final FocusNode _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onName);
  }

  void _onName() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller.removeListener(_onName);
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _save() {
    final name = _controller.text.trim();
    if (name.isEmpty) return;
    Navigator.pop(context, name);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = _controller.text.trim();
    final radius = BorderRadius.circular(AppConstants.editFieldRadius);
    final outline = BorderSide(color: theme.dividerColor);
    return AlertDialog(
      title: Text('Add store', style: theme.textTheme.titleLarge),
      content: TextField(
        controller: _controller,
        focusNode: _focus,
        textCapitalization: TextCapitalization.words,
        style: theme.textTheme.titleMedium,
        decoration: InputDecoration(
          isDense: true,
          filled: true,
          fillColor: theme.cardColor,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: AppConstants.editSheetFieldPadding,
            vertical: 14,
          ),
          enabledBorder: OutlineInputBorder(borderRadius: radius, borderSide: outline),
          border: OutlineInputBorder(borderRadius: radius, borderSide: outline),
          focusedBorder: OutlineInputBorder(
            borderRadius: radius,
            borderSide: const BorderSide(color: AppColors.primaryAction, width: 2),
          ),
        ),
        onSubmitted: (_) => _save(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: name.isEmpty ? null : _save,
          child: Text('Save', style: TextStyle(color: name.isEmpty ? null : AppColors.primaryAction)),
        ),
      ],
    );
  }
}
