import 'package:flutter/foundation.dart';

import '../engine/write_status.dart';

/// The outcome of the list writes the app already sends.
class WriteStatus extends ChangeNotifier {
  static final WriteStatus instance = WriteStatus._();

  WriteStatus._();

  final WriteLedger ledger = WriteLedger();

  WriteOutcome get outcome => ledger.outcome;

  Future<T> follow<T>(Future<T> write) {
    ledger.begin();
    notifyListeners();
    return write.then((value) {
      ledger.finish(true);
      notifyListeners();
      return value;
    }, onError: (Object error, StackTrace stack) {
      ledger.finish(false);
      notifyListeners();
      Error.throwWithStackTrace(error, stack);
    });
  }
}

Future<T> trackListWrite<T>(Future<T> write) => WriteStatus.instance.follow(write);
