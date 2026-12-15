// A count with its noun, in both languages.
//
// "1 walks" is not a translation problem, it is a missing form. English has two
// forms and Arabic has six, and this pins both, plus the sentence that carries
// two counts at once.
import 'package:flutter_test/flutter_test.dart';
import 'package:walkingplan/core/l10n/strings.dart';

void main() {
  final en = Strings('en');
  final ar = Strings('ar');

  test('English counts in one and other', () {
    expect(en.plural('totalWalks', 0), '0 walks done');
    expect(en.plural('totalWalks', 1), '1 walk done');
    expect(en.plural('totalWalks', 2), '2 walks done');
    expect(en.plural('totalWalks', 11), '11 walks done');
    expect(en.plural('weeksNoun', 1), '1 week');
    expect(en.plural('weeksNoun', 8), '8 weeks');
    expect(en.plural('walksNoun', 1), '1 walk');
    expect(en.plural('walksNoun', 24), '24 walks');
    expect(en.plural('planWalkCount', 1), '1 walk');
    expect(en.plural('planWalkCount', 4), '4 walks');
  });

  test('Arabic counts in all six of its forms', () {
    expect(ar.plural('totalWalks', 0), 'لا مشيات بعد');
    expect(ar.plural('totalWalks', 1), 'مشية واحدة');
    expect(ar.plural('totalWalks', 2), 'مشيتان');
    expect(ar.plural('totalWalks', 3), '3 مشيات');
    expect(ar.plural('totalWalks', 10), '10 مشيات');
    expect(ar.plural('totalWalks', 11), '11 مشية منجزة');
    expect(ar.plural('totalWalks', 99), '99 مشية منجزة');
    expect(ar.plural('totalWalks', 100), '100 مشية منجزة');
    expect(ar.plural('weeksNoun', 1), 'أسبوع واحد');
    expect(ar.plural('weeksNoun', 2), 'أسبوعان');
    expect(ar.plural('weeksNoun', 4), '4 أسابيع');
    expect(ar.plural('weeksNoun', 11), '11 أسبوعًا');
    expect(ar.plural('walksNoun', 3), '3 مشيات');
    expect(ar.plural('walksNoun', 24), '24 مشية');
  });

  test('the plan card states both numbers with their own nouns', () {
    expect(en.planMeta(8, 24), '8 weeks · 24 walks');
    expect(en.planMeta(1, 1), '1 week · 1 walk');
    expect(ar.planMeta(8, 24), '8 أسابيع · 24 مشية');
    expect(ar.planMeta(1, 1), 'أسبوع واحد · مشية واحدة');
  });

  test('no count in either language produces "1 walks" or its Arabic twin',
      () {
    final arabicIndic = RegExp(r'[٠-٩]');
    final offenders = <String>[];
    for (var n = 0; n <= 200; n++) {
      for (final key in ['totalWalks', 'planWalkCount', 'weeksNoun', 'walksNoun']) {
        final e = en.plural(key, n);
        final a = ar.plural(key, n);
        if (RegExp(r'\b1 (walks|weeks)\b').hasMatch(e)) offenders.add('$key/$n: $e');
        if (arabicIndic.hasMatch(a)) offenders.add('$key/$n in Arabic: $a');
        if (a.contains('{') || e.contains('{')) offenders.add('$key/$n left a placeholder');
      }
    }
    expect(offenders, isEmpty, reason: offenders.join('\n'));
  });
}
