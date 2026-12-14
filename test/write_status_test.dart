import 'package:flutter_test/flutter_test.dart';
import 'package:listicle_v2/engine/write_status.dart';

void main() {
  test('a save stays in flight until every write in the burst finishes', () {
    final ledger = WriteLedger();
    expect(writeStatusLabel(ledger.outcome), 'No saves yet');
    ledger.begin();
    ledger.begin();
    expect(ledger.outcome, WriteOutcome.saving);
    ledger.finish(true);
    expect(ledger.outcome, WriteOutcome.saving);
    ledger.finish(true);
    expect(ledger.outcome, WriteOutcome.succeeded);
    expect(writeStatusLabel(ledger.outcome), 'Saved');
  });

  test('one failure in a burst means the save did not succeed', () {
    final ledger = WriteLedger();
    ledger.begin();
    ledger.begin();
    ledger.finish(false);
    expect(ledger.outcome, WriteOutcome.saving);
    ledger.finish(true);
    expect(ledger.outcome, WriteOutcome.failed);
    expect(writeStatusLabel(ledger.outcome), 'Not saved');

    ledger.begin();
    ledger.finish(true);
    expect(ledger.outcome, WriteOutcome.succeeded);
  });
}
