import 'package:flutter_test/flutter_test.dart';

import 'package:examcountdown/core/l10n.dart';
import 'package:examcountdown/ui/signature.dart';

// The dial's load line used to be one hand-built sentence: "$hours ساعة على
// $topics موضوعاً", one form for every count and the topics noun in the wrong
// case after على. It is now two keys composed, with the rate as a third. Each
// count key is read at 1, 2, 3, 5 and 11, because the dual and the eleven-and-up
// form are the two a hand-written sentence gets wrong.
void main() {
  final ar = L('ar', baseStrings['ar']!);
  final en = L('en', baseStrings['en']!);
  // The table isolates a Latin digit run inside Arabic with U+2066/U+2069 so it
  // renders in the right direction. That is the engine doing its job, so the
  // comparisons read the words and ignore the isolates.
  String plain(String s) => s.replaceAll('\u2066', '').replaceAll('\u2069', '');
  String a(String key, int n) => plain(countedNoun(true, key, n));

  group('hoursCount', () {
    test('1', () {
      expect(a('hoursCount', 1), 'ساعة واحدة');
      expect(plain(countedNoun(false, 'hoursCount', 1)), '1 hour');
    });
    test('2', () => expect(a('hoursCount', 2), 'ساعتان'));
    test('3', () => expect(a('hoursCount', 3), '3 ساعات'));
    test('5', () => expect(a('hoursCount', 5), '5 ساعات'));
    test('11', () => expect(a('hoursCount', 11), '11 ساعة'));
  });

  group('topicsOn, the genitive the sentence needs after على', () {
    test('1', () {
      expect(a('topicsOn', 1), 'موضوعٍ واحد');
      expect(plain(countedNoun(false, 'topicsOn', 1)), '1 topic');
    });
    test('2', () => expect(a('topicsOn', 2), 'موضوعين'));
    test('3', () => expect(a('topicsOn', 3), '3 مواضيع'));
    test('5', () => expect(a('topicsOn', 5), '5 مواضيع'));
    test('11', () => expect(a('topicsOn', 11), '11 موضوعاً'));
    test('it is not the nominative key', () {
      expect(a('topicsOn', 1), isNot(a('topicsCount', 1)));
      expect(a('topicsOn', 2), isNot(a('topicsCount', 2)));
    });
  });

  group('the sentence, composed at the counts a dial can reach', () {
    test('one hour on one topic', () {
      expect(plain(planLoad(ar, true, 1, 1, 1.0)), 'ساعة واحدة على موضوعٍ واحد · ساعة واحدة لكل موضوع');
    });
    test('two hours on two topics', () {
      expect(plain(planLoad(ar, true, 2, 2, 1.0)), 'ساعتان على موضوعين · ساعة واحدة لكل موضوع');
    });
    test('three hours on five topics', () {
      expect(plain(planLoad(ar, true, 3, 5, 0.6)), '3 ساعات على 5 مواضيع · 0.6 ساعة لكل موضوع');
    });
    test('eleven hours on eleven topics', () {
      expect(plain(planLoad(ar, true, 11, 11, 1.0)), '11 ساعة على 11 موضوعاً · ساعة واحدة لكل موضوع');
    });
    test('the English side reads the same way', () {
      expect(plain(planLoad(en, false, 3, 5, 0.6)), '3 hours across 5 topics · 0.6 h each');
    });
  });

  group('the rate, one and two in words and anything else as a decimal', () {
    test('1.0 is ساعة واحدة, not 1.0 ساعة', () {
      expect(plain(planLoad(ar, true, 4, 4, 1.0)), endsWith('ساعة واحدة لكل موضوع'));
    });
    test('2.0 is ساعتان', () {
      expect(plain(planLoad(ar, true, 4, 2, 2.0)), endsWith('ساعتان لكل موضوع'));
    });
    test('1.5 keeps the decimal', () {
      expect(plain(planLoad(ar, true, 3, 2, 1.5)), endsWith('1.5 ساعة لكل موضوع'));
    });
  });

  group('a count that is not a whole number takes the singular', () {
    test('1.5 hours', () {
      expect(plain(planLoad(ar, true, 1.5, 1, 1.5)), '1.5 ساعة على موضوعٍ واحد · 1.5 ساعة لكل موضوع');
    });
    test('2.5 topics', () {
      expect(plain(planLoad(ar, true, 5, 2.5, 2.0)), startsWith('5 ساعات على 2.5 موضوع'));
    });
  });
}
