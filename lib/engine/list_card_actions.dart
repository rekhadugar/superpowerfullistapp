/// Actions on a Lists card menu.
enum ListCardAction { share, stopSharing, shareText, rename, delete, leave }

/// Owner actions, then the editor's leave. Stop sharing is only for an owner
/// whose list already has someone else on it.
List<ListCardAction> listCardActions({
  required bool isOwner,
  required int editorCount,
}) {
  if (!isOwner) {
    return const [ListCardAction.shareText, ListCardAction.leave];
  }
  return [
    ListCardAction.share,
    if (editorCount > 1) ListCardAction.stopSharing,
    ListCardAction.shareText,
    ListCardAction.rename,
    ListCardAction.delete,
  ];
}

String listCardActionLabel(ListCardAction action) {
  return switch (action) {
    ListCardAction.share => 'Share',
    ListCardAction.stopSharing => 'Stop sharing',
    ListCardAction.shareText => 'Share as text',
    ListCardAction.rename => 'Rename',
    ListCardAction.delete => 'Delete',
    ListCardAction.leave => 'Leave',
  };
}
