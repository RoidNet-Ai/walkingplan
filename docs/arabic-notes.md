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

## Third read, 21 December 2026 (a third reader, table and the whole why layer)

UI: all 135 English keys against their 151 Arabic keys, read again. No defect
found in the table this time - the walkDoneBody fix recorded above is in, and the
medical disclaimer, the counts and the six Arabic plural forms read correctly.

Content: the gap this file declared - "the why, outdoor and indoor bodies were
spot-read, not read in full" - is closed for the why layer. All 66 why paragraphs
were read against their English, all 18 week focuses, and the 3 level summaries.
The outdoor and indoor instructions were spot-read (8 of 66 pairs), not read in
full; that part of the gap stands.

Strings changed: 2, both in `assets/plan/plans.json`, both inside content that the
UI-table pass cannot see.

- wrong name: week 1 day 3 of the first level said ثلاث نزهات قصيرة في الأسبوع for
  "Three short walks in one week". نزهة is an outing or a picnic; the app's word
  for a walk is مشية in the tab, the plan, the timer and the paywall. Now ثلاث
  مشيات قصيرة.
- grammar, not meaning: "One gentle slope teaches your legs something flat ground
  cannot" read ما لا يعلمه الأرض المستوي - the verb masculine and the adjective
  unagreed with a feminine noun. Now ما لا تُعلّمه الأرض المستوية.

## How much was looked at (third read)

UI: 135 of 135 English keys and their 151 Arabic keys. Content: 3 of 3 level
summaries, 18 of 18 week focuses, 66 of 66 why paragraphs, 66 of 66 walk titles,
8 of 66 outdoor and 8 of 66 indoor instructions. Not read: the other 58 outdoor
and indoor pairs, which are one-line route instructions.

Gates, run here on Flutter 3.50.3: `flutter analyze --no-fatal-infos` no issues;
`flutter test` 101 passed, 1 skipped. The digits guard (`content_digits_test`)
still passes with the two content edits. No golden moved.

## A class half-fixed looks done

Read the strings as a class, not one at a time. Three classes have bitten this
audit four separate times: a count with its noun dropped ("{n}" where the English
says "{n} questions"), one label for two different actions, and one thing named
two ways in the same app. When you fix one member of a class, find every other
member in the same file before you close the app - the next reader will not
re-open it, and a half-fixed class reads exactly like a finished one. In this
fleet the count strings are the ones most often left half-fixed: check every
string whose English contains a number.

## Third read, continued (the 58 instructions)

The gap above - 58 of 66 outdoor and indoor instructions spot-read - is closed.
All 66 outdoor and all 66 indoor instructions were read against their English.

Strings changed: 3, all in `assets/plan/plans.json`.

- wrong word: outdoor #44 said افحص نفسك كل خمس دقائق for "Check your breathing
  every five minutes". نفسك is "yourself"; the word meant is النَّفَس. Now افحص
  تنفّسك كل خمس دقائق.
- wrong word, and this one could be acted on wrongly: outdoor #36 said ثماني عشرة
  دقيقة؛ ارجع عند التاسعة for "Eighteen minutes; turn back at nine". عند التاسعة
  reads as nine o'clock. The English means nine minutes in. Now ارجع عند الدقيقة
  التاسعة.
- dropped content: indoor #27 said عشر دقائق لفّات وأنت تسمع برنامجًا في الراديو for
  "while a radio programme or a podcast plays" - the podcast, which is what most
  people would actually use, was missing. Added.

Nothing else changed. The rest of the 132 instructions say what the English says,
including the rain versions, the stairs variants and the breathing checks that ask
you to hum or speak a sentence.

## How much was looked at (now complete for this app's content)

UI: 135 of 135 English keys and their 151 Arabic keys. Content: 3 of 3 level
summaries, 18 of 18 week focuses, 66 of 66 why paragraphs, 66 of 66 walk titles,
66 of 66 outdoor instructions, 66 of 66 indoor instructions. Nothing in this app
is unread.

Gates: analyze clean, `flutter test -j 4` 101 passed, 1 skipped.

## Second pass over the time and distance words

After fixing "ارجع عند التاسعة", every outdoor and indoor instruction was swept
again for the same shape: an ordinal that can read as a clock time, or a bare
number after ارجع / توقّف / اقطع. Four strings name a point in the walk - ارجع عند
نصف الوقت, ارجع عند المنتصف, دندن دقيقة في منتصف المشي, and the fixed ارجع عند
الدقيقة التاسعة - and none of the others names a time without its unit. No
further change.
