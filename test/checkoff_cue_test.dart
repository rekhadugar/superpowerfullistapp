import 'package:flutter_test/flutter_test.dart';
import 'package:listicle_v2/engine/checkoff_cue.dart';

void main() {
  test('fast taps turn green together and collapse one at a time', () {
    final cue = CheckoffCue();

    expect(cue.queue(['milk', 'eggs']), ['milk', 'eggs']);
    expect(cue.isTinted('milk'), isTrue);
    expect(cue.isTinted('eggs'), isTrue);
    expect(cue.heightFactor('milk'), 1);
    expect(cue.heightFactor('eggs'), 1);

    final stillHolding = cue.advance(const Duration(milliseconds: 100));
    expect(stillHolding, isEmpty);
    expect(cue.collapsingId, 'milk');
    expect(cue.heightFactor('milk'), 1);
    expect(cue.heightFactor('eggs'), 1);

    final midCollapse = cue.advance(CheckoffCue.hold + const Duration(milliseconds: 120));
    expect(midCollapse, isEmpty);
    expect(cue.heightFactor('milk'), lessThan(1));
    expect(cue.heightFactor('eggs'), 1);

    final finishedFirst = cue.advance(const Duration(milliseconds: 20));
    expect(finishedFirst, ['milk']);
    expect(cue.isTinted('milk'), isFalse);
    expect(cue.collapsingId, 'eggs');
    expect(cue.heightFactor('eggs'), 1);
  });

  test('undo drops a waiting row and does not commit it', () {
    final cue = CheckoffCue();
    cue.queue(['milk', 'eggs']);
    cue.advance(const Duration(milliseconds: 20));

    expect(cue.cancel(['eggs']), ['eggs']);
    expect(cue.isTinted('eggs'), isFalse);

    final done = cue.advance(CheckoffCue.hold + CheckoffCue.collapse);
    expect(done, ['milk']);
    expect(cue.isIdle, isTrue);
  });
}
