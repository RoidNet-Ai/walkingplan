// Arabic UI shows Arabic-Indic digits. This guard fails if a Latin digit ever
// reaches a string a user can read.
import 'package:flutter_test/flutter_test.dart';
import 'package:walkingplan/core/l10n/digits.dart';
import 'package:walkingplan/core/l10n/strings.dart';

final _latinDigit = RegExp(r'[0-9]');

void main() {
  test('the converter maps digits and the decimal separator', () {
    expect(arabicDigits('1 من 8'), '١ من ٨');
    expect(arabicDigits('01:12'), '٠١:١٢');
    expect(arabicDigits('4.5'), '٤٫٥');
  });

  test('no Arabic string in the table renders a Latin digit', () {
    final strings = Strings('ar');
    final offenders = <String>[];
    for (final key in Strings.arabicTable.keys) {
      final rendered = strings.t(key, {
        'n': '1',
        'w': '2',
        'd': '3',
        'i': '4',
        'v': '01:12',
      });
      if (_latinDigit.hasMatch(rendered)) offenders.add('$key = $rendered');
    }
    expect(offenders, isEmpty, reason: offenders.join('\n'));
  });

  test('minutes carries Arabic-Indic digits in Arabic only', () {
    expect(Strings('ar').minutes(7), '٧ دقائق');
    expect(Strings('ar').minutes(21), '٢١ دقيقة');
    expect(Strings('en').minutes(7), contains('7'));
  });
}
