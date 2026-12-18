import 'package:flutter_test/flutter_test.dart';

import '../../../integration_test/wer.dart';

void main() {
  test('word error rate counts substitutions, deletions and insertions', () {
    expect(wordErrorRate('I built a dashboard', 'I built a dashboard.'), 0);
    expect(wordErrorRate('I built a dashboard', 'I build a dashboard'), 0.25);
    expect(wordErrorRate('um I built it', 'I built it'), 0.25);
    expect(wordErrorRate('I built it', 'so I built it'), closeTo(1 / 3, 1e-9));
    expect(wordErrorRate('from two hours to ten minutes', 'from 2 hours to 10 minutes'), 0);
  });

  test('fillers kept is the share of spoken ums and uhs in the transcript', () {
    expect(fillersKept('um I uh built it', 'I built it'), 0);
    expect(fillersKept('um I uh built it', 'Um, I built it'), 0.5);
    expect(fillersKept('because, um, the tests', 'because, U.M., the tests'), 1);
    expect(fillersKept('I built it', 'I built it'), 1);
  });
}
