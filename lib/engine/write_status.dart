/// What the last list save is doing. This records writes the app already makes.
enum WriteOutcome { none, saving, succeeded, failed }

/// Several saves can be in flight together. The row stays on Saving until they
/// finish. One failure in that burst means the last save did not succeed.
class WriteLedger {
  WriteOutcome outcome = WriteOutcome.none;
  int _pending = 0;
  bool _failedWhileBusy = false;

  void begin() {
    _pending++;
    outcome = WriteOutcome.saving;
  }

  void finish(bool ok) {
    if (_pending == 0) return;
    _pending--;
    if (!ok) _failedWhileBusy = true;
    if (_pending > 0) {
      outcome = WriteOutcome.saving;
      return;
    }
    outcome = _failedWhileBusy ? WriteOutcome.failed : WriteOutcome.succeeded;
    _failedWhileBusy = false;
  }
}

String writeStatusLabel(WriteOutcome outcome) {
  switch (outcome) {
    case WriteOutcome.none:
      return 'No saves yet';
    case WriteOutcome.saving:
      return 'Saving';
    case WriteOutcome.succeeded:
      return 'Saved';
    case WriteOutcome.failed:
      return 'Not saved';
  }
}
