# Arabic notes - Walking Plan

Read this before adding or changing an Arabic string in this app.

## What an audit found (20 December 2026)

Strings changed: 1 - one wrong word, and it left a sentence unfinished.

`walkDoneBody` read "مشيت {n} دقيقة. في المرة القادمة حين تكون جاهزًا." for "You
walked {n} minutes. Same time when you are ready." The second sentence has no
verb and no object: "next time, when you are ready" - the word that makes it a
sentence, "same time", was dropped. Now المدة نفسها حين تكون جاهزًا.

Nothing else was changed. This app's Arabic is strong, and the medical line is
the part that had to be right: the disclaimer says it is not medical advice, does
not diagnose or treat, promises no change in weight or body, counts no calories
and measures no body, names the conditions that need a doctor first (heart, blood
pressure, diabetes, joints or back, pregnancy, long inactivity), and says stop and
seek help for chest pain, dizziness or unusual breathlessness. All of that is
there, in full, in both languages.

## The content

`assets/plan/plans.json` holds three levels, and every string in it is an
Arabic/English pair in the same object (nameAr/nameEn, summaryAr/summaryEn,
focusAr/focusEn, titleAr/titleEn, whyAr/whyEn, outdoorAr/outdoorEn,
indoorAr/indoorEn), so the pair cannot drift the way a positional dump can.

Read in full, both languages: 3 level names and summaries, all 18 week focuses,
and all 76 walk titles. Checked structurally across all 76 walks: no empty field
in either language and no Latin word left inside an Arabic body. The why, outdoor
and indoor bodies were spot-read, not read in full - that is about 60 paragraphs
and it was not done here.

Digits: the JSON carries Arabic-Indic numerals (٨ أسابيع) and the screens pass
content through `trData` -> `latinDigits`, so the owner's rule holds - Latin
digits everywhere, in every screenshot. Verified by the repo's own
content_digits_test, which is part of the suite that ran green.

## The three cross-string checks

One word for two things: none found. One thing with two names: none found - مشية
is the walk everywhere (tab, plan, timer, paywall), المستوى is the level, اليوم
is a day of the plan. Register: MSA throughout, no dialect, and the second-person
address stays consistent.

## How much was looked at

UI: 135 of 135 English keys and their 151 Arabic keys, all read (the extra Arabic
keys are the _zero/_two/_few/_many forms of four count strings - the app carries
the full six-form Arabic plural, not a singular/plural pair). Content: 3 of 3
level names and summaries, 18 of 18 week focuses, 76 of 76 walk titles; the
longer bodies spot-read.

Gates, run here: Flutter 3.50.3, `flutter analyze` no issues, `flutter test` 100
passed, 1 skipped. No l10n generation in this repo (the table is hand-written).

## Traps for the next reader

- Parse the string table as Dart, not line by line. An entry written across two
  lines read singly invents a missing key, and adding it back breaks the build
  with a duplicate.
- The goldens in this fleet reproduce exactly on Flutter 3.50.3 (download the
  linux stable tarball, unpack, put bin on PATH, set PUB_CACHE), so a golden that
  moves moved because of an edit and not because of the machine.
