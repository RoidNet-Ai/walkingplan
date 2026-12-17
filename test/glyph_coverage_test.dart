// A box where a glyph belongs is the defect this test exists for: a character
// the app can put on screen that the face drawing it does not carry is drawn by
// whatever the device happens to provide, and a device without that glyph shows
// the reader a box. This holds every shipped string to the faces that actually
// draw it.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:walkingplan/core/l10n/strings.dart';

/// The codepoints a TrueType file actually maps, read from its cmap table.
/// Format 4 is read through its idRangeOffset rather than as a flat range: a
/// segment can claim a block of codepoints and map them all to .notdef, and a
/// checker that ignored that would pass text the font cannot draw.
Set<int> coverage(String path) {
  final bytes = ByteData.sublistView(File(path).readAsBytesSync());
  final covered = <int>{};
  final numTables = bytes.getUint16(4);
  var cmapOffset = -1;
  for (var i = 0; i < numTables; i++) {
    final rec = 12 + i * 16;
    final tag = String.fromCharCodes([
      bytes.getUint8(rec),
      bytes.getUint8(rec + 1),
      bytes.getUint8(rec + 2),
      bytes.getUint8(rec + 3),
    ]);
    if (tag == 'cmap') cmapOffset = bytes.getUint32(rec + 8);
  }
  if (cmapOffset < 0) throw StateError('$path has no cmap table');
  final subtables = bytes.getUint16(cmapOffset + 2);
  for (var i = 0; i < subtables; i++) {
    final rec = cmapOffset + 4 + i * 8;
    final sub = cmapOffset + bytes.getUint32(rec + 4);
    final format = bytes.getUint16(sub);
    if (format == 4) {
      final segX2 = bytes.getUint16(sub + 6);
      final segments = segX2 ~/ 2;
      final ends = sub + 14;
      final starts = ends + segX2 + 2;
      final deltas = starts + segX2;
      final rangeOffsets = deltas + segX2;
      for (var s = 0; s < segments; s++) {
        final start = bytes.getUint16(starts + s * 2);
        final end = bytes.getUint16(ends + s * 2);
        if (start == 0xFFFF) continue;
        final delta = bytes.getInt16(deltas + s * 2);
        final rangeOffset = bytes.getUint16(rangeOffsets + s * 2);
        for (var c = start; c <= end; c++) {
          int glyph;
          if (rangeOffset == 0) {
            glyph = (c + delta) & 0xFFFF;
          } else {
            final at = rangeOffsets + s * 2 + rangeOffset + 2 * (c - start);
            if (at + 1 >= bytes.lengthInBytes) continue;
            glyph = bytes.getUint16(at);
            if (glyph != 0) glyph = (glyph + delta) & 0xFFFF;
          }
          if (glyph != 0) covered.add(c);
        }
      }
    } else if (format == 12) {
      final groups = bytes.getUint32(sub + 12);
      for (var g = 0; g < groups; g++) {
        final at = sub + 16 + g * 12;
        final start = bytes.getUint32(at);
        final end = bytes.getUint32(at + 4);
        final glyph = bytes.getUint32(at + 8);
        if (glyph == 0) continue;
        for (var c = start; c <= end; c++) {
          covered.add(c);
        }
      }
    }
  }
  return covered;
}

/// A line break is a break, not a glyph: the tables carry newlines in the long
/// paragraphs, and no face maps them.
bool drawn(int rune) => rune >= 0x20 && rune != 0x7F;

/// Every string the tables answer for [lang] that [face] cannot draw.
List<String> uncoveredBy(String lang, Set<int> face) {
  final missing = <String>[];
  final s = Strings(lang);
  for (final key in Strings.debugKeys) {
    for (final rune in s.t(key).runes) {
      if (!drawn(rune) || face.contains(rune)) continue;
      missing.add('$lang/$key U+${rune.toRadixString(16).toUpperCase()}');
    }
  }
  return missing.toSet().toList();
}

void main() {
  final faces = {
    'Almarai Regular': coverage('assets/fonts/almarai/Almarai-Regular.ttf'),
    'Almarai Bold': coverage('assets/fonts/almarai/Almarai-Bold.ttf'),
    'Almarai ExtraBold': coverage('assets/fonts/almarai/Almarai-ExtraBold.ttf'),
    'Noto Regular': coverage('assets/fonts/noto/NotoSans-Regular.ttf'),
    'Noto Bold': coverage('assets/fonts/noto/NotoSans-Bold.ttf'),
  };

  test('every Arabic string is drawable in every Almarai weight', () {
    // Arabic draws in Almarai, and the theme sets w400, w700 and w800 in three
    // separate files. A weight that lacked a glyph would box exactly the
    // headings and buttons.
    const weights = ['Almarai Regular', 'Almarai Bold', 'Almarai ExtraBold'];
    for (final name in weights) {
      final missing = uncoveredBy('ar', faces[name]!);
      expect(missing, isEmpty, reason: '$name: ${missing.join(', ')}');
    }
  });

  test('every English string is drawable in Noto Sans, regular and bold', () {
    const weights = ['Noto Regular', 'Noto Bold'];
    for (final name in weights) {
      final missing = uncoveredBy('en', faces[name]!);
      expect(missing, isEmpty, reason: '$name: ${missing.join(', ')}');
    }
  });


  test('every character the code writes into the UI has a glyph', () {
    // Literals in the source, not only the tables: a unit suffix or a separator
    // written straight into a widget is just as visible to the reader.
    final shipped = <int>{};
    for (final face in faces.values) {
      shipped.addAll(face);
    }
    final missing = <String>[];
    final literal = RegExp(r"'([^'\\\n]|\\.)*'");
    for (final file in Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))) {
      for (final match in literal.allMatches(file.readAsStringSync())) {
        final text = match.group(0)!;
        for (final rune in text.runes) {
          if (rune == 0x5C) continue; // the escape character itself
          if (drawn(rune) && !shipped.contains(rune)) {
            missing.add(
              '${file.path} U+${rune.toRadixString(16).toUpperCase()} in $text',
            );
          }
        }
      }
    }
    expect(missing.toSet(), isEmpty, reason: missing.toSet().join('\n'));
  });

  test('the check can fail: a face does not cover what it does not carry', () {
    expect(faces['Noto Regular']!.contains(0x627), isFalse,
        reason: 'Noto Sans has no Arabic, so English draws an Arabic word only '
            'through the Almarai fallback; if this passes the parser is not '
            'reading glyphs and the tests above prove nothing');
    expect(faces['Almarai Regular']!.contains(0x1F600), isFalse,
        reason: 'no emoji in the Arabic face');
    expect(faces['Almarai Regular']!.contains(0x2014), isTrue,
        reason: 'the em dash the app writes');
    expect(faces['Almarai Regular']!.contains(0x0A), isFalse,
        reason: 'a newline has no glyph, which is why the loops skip control '
            'characters instead of reporting them as missing');
  });

  test('the tables were read: counts, so a read that found nothing cannot pass', () {
    // Every other test in this file asserts that a list of misses is empty. A
    // table read that returned nothing satisfies that trivially, so the counts
    // are asserted as floors: 151 keys in each of ar and en, 302 table strings
    // measured at this head in proof run 50023954282 on 2026-12-17, floored
    // well under that so ordinary copy edits do not trip it and an empty read
    // does not pass it. Both counts are printed so the numbers are visible.
    var keys = 0;
    var characters = 0;
    for (final lang in const ['ar', 'en']) {
      final s = Strings(lang);
      for (final key in Strings.debugKeys) {
        keys++;
        characters += s.t(key).length;
      }
    }
    expect(keys, greaterThan(200),
        reason: 'only $keys table strings were read, which is too few to be the '
            'shipped copy, so a pass here would mean nothing');
    expect(characters, greaterThan(3000),
        reason: 'only $characters characters were read');
    print('glyph tables read: $keys strings, $characters characters');
  });

}
