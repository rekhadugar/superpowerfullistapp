export type ItemAlertKind = 'added' | 'removed' | 'checked';

export interface ItemAlert {
  kind: ItemAlertKind;
  actorId: string;
  title: string;
}

function flag(data: Record<string, unknown> | null | undefined, key: string): boolean {
  return data?.[key] === true;
}

function text(data: Record<string, unknown> | null | undefined, key: string): string {
  const value = data?.[key];
  return typeof value === 'string' ? value.trim() : '';
}

/// An add is a new item that is still on the list.
/// A remove is isDeleted becoming true. A check-off is isCompleted becoming true
/// while the item stays on the list. Other item writes send nothing.
export function itemAlert(
  before: Record<string, unknown> | null,
  after: Record<string, unknown> | null,
): ItemAlert | null {
  if (!after || flag(after, 'isDeleted')) {
    if (before && !flag(before, 'isDeleted') && after && flag(after, 'isDeleted')) {
      const actorId = text(after, 'updatedBy');
      if (!actorId) return null;
      return { kind: 'removed', actorId, title: text(after, 'title') || text(before, 'title') };
    }
    return null;
  }

  const actorId = text(after, 'updatedBy');
  if (!actorId) return null;

  if (!before) {
    return { kind: 'added', actorId, title: text(after, 'title') };
  }
  if (!flag(before, 'isCompleted') && flag(after, 'isCompleted') && !flag(after, 'isDeleted')) {
    return { kind: 'checked', actorId, title: text(after, 'title') || text(before, 'title') };
  }
  return null;
}

/// Editors of a shared list, except the person who made the change.
export function alertRecipients(editors: unknown, actorId: string): string[] {
  if (!Array.isArray(editors)) return [];
  const ids = editors.filter((id): id is string => typeof id === 'string' && id.length > 0);
  if (new Set(ids).size < 2) return [];
  return [...new Set(ids.filter((id) => id !== actorId))];
}

export function itemAlertCopy(
  listName: string,
  actorName: string,
  alert: ItemAlert,
): { title: string; body: string } {
  const list = listName.trim() || 'a list';
  const who = actorName.trim() || 'Someone';
  const item = alert.title || 'an item';
  if (alert.kind === 'added') {
    return { title: list, body: `${who} added ${item}` };
  }
  if (alert.kind === 'removed') {
    return { title: list, body: `${who} removed ${item}` };
  }
  return { title: list, body: `${who} checked off ${item}` };
}

export function invitationCopy(listName: string): { title: string; body: string } {
  const list = listName.trim() || 'a list';
  return { title: 'List invitation', body: `You were invited to ${list}` };
}
