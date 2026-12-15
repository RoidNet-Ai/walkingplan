// Latin digits (0-9) in every language, Arabic included (owner rule
// 2026-12-15). This guard fails if an Arabic-Indic digit ever reaches a
// string a user can read.
import 'package:flutter_test/flutter_test.dart';
import 'package:walkingplan/core/l10n/digits.dart';
import 'package:walkingplan/core/l10n/strings.dart';

final _arabicIndic = RegExp(r'[٠-٩]');

void main() {
  test('the converter maps Arabic-Indic digits to Latin', () {
    expect(latinDigits('١ من ٨'), '1 من 8');
    expect(latinDigits('٠١:١٢'), '01:12');
    expect(latinDigits('٤٫٥'), '4.5');
    expect(latinDigits('١٬٠٠٠'), '1,000');
    expect(latinDigits('5 دقائق'), '5 دقائق');
  });

  test('no Arabic string in the table renders an Arabic-Indic digit', () {
    final strings = Strings('ar');
    final offenders = <String>[];
    expect(Strings.arabicTable.keys, isNotEmpty);
    for (final key in Strings.arabicTable.keys) {
      final rendered = strings.t(key, {
        'n': '1', 'w': '2', 'd': '3', 'i': '4', 'v': '01:12',
        'a': '6', 'b': '8', 'free': '9', 'locked': '15',
        'done': '3', 'total': '24', 'phone': '123',
      });
      if (_arabicIndic.hasMatch(rendered)) offenders.add('$key = $rendered');
    }
    expect(offenders, isEmpty, reason: offenders.join('\n'));
  });

  test('minutes carries Latin digits in Arabic too', () {
    expect(Strings('ar').minutes(7), '7 دقائق');
    expect(Strings('ar').minutes(21), '21 دقيقة');
    expect(Strings('en').minutes(7), contains('7'));
  });
}
