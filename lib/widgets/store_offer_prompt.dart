import 'package:flutter/material.dart';

import '../engine/store_offer.dart';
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
  bool _editing = false;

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

  void _edit() {
    setState(() => _editing = true);
    _focus.requestFocus();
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
    return AlertDialog(
      title: Text('Add store', style: theme.textTheme.titleLarge),
      content: _editing
          ? TextField(
              controller: _controller,
              focusNode: _focus,
              textCapitalization: TextCapitalization.words,
              autofocus: true,
              style: theme.textTheme.titleMedium,
              decoration: const InputDecoration(isDense: true),
              onSubmitted: (_) => _save(),
            )
          : GestureDetector(
              onTap: _edit,
              behavior: HitTestBehavior.opaque,
              child: Text(widget.initial, style: theme.textTheme.titleMedium),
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
