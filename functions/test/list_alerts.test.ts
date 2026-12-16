import assert from 'node:assert/strict';
import test from 'node:test';

import { alertRecipients, invitationCopy, itemAlert, itemAlertCopy } from '../src/list_alerts';

test('a new item alerts as an add', () => {
  const alert = itemAlert(null, { title: 'Milk', updatedBy: 'a', isDeleted: false });
  assert.deepEqual(alert, { kind: 'added', actorId: 'a', title: 'Milk' });
});

test('a delete alerts as a remove', () => {
  const alert = itemAlert(
    { title: 'Milk', isDeleted: false, updatedBy: 'a' },
    { title: 'Milk', isDeleted: true, updatedBy: 'b' },
  );
  assert.equal(alert?.kind, 'removed');
  assert.equal(alert?.actorId, 'b');
});

test('a check-off alerts, and an aisle change does not', () => {
  const checked = itemAlert(
    { title: 'Milk', isCompleted: false, isDeleted: false },
    { title: 'Milk', isCompleted: true, isDeleted: false, updatedBy: 'a' },
  );
  assert.equal(checked?.kind, 'checked');
  assert.equal(
    itemAlert(
      { title: 'Milk', category: 'Dairy', isCompleted: false },
      { title: 'Milk', category: 'Dairy & Eggs', isCompleted: false, updatedBy: 'a' },
    ),
    null,
  );
});

test('a write with no actor sends nothing', () => {
  assert.equal(itemAlert(null, { title: 'Milk', isDeleted: false }), null);
});

test('only the other editors of a shared list are notified', () => {
  assert.deepEqual(alertRecipients(['a', 'b', 'a'], 'a'), ['b']);
  assert.deepEqual(alertRecipients(['a'], 'a'), []);
});

test('the notification names the list, the person, and the item', () => {
  assert.deepEqual(
    itemAlertCopy('Groceries', 'Rekha', { kind: 'added', actorId: 'a', title: 'Milk' }),
    { title: 'Groceries', body: 'Rekha added Milk' },
  );
  assert.deepEqual(invitationCopy('Party'), { title: 'List invitation', body: 'You were invited to Party' });
});
