import 'package:material_ui/material_ui.dart';

import 'digits.dart';

/// String table. All user-facing text goes through here so a locale
/// can be added later by adding one more map.
class Strings {
  Strings(this.code);
  final String code;

  static Strings of(BuildContext context) =>
      Strings(Localizations.localeOf(context).languageCode);

  String t(String key, [Map<String, String> args = const {}]) {
    var value = (_table[code] ?? _table['en']!)[key] ?? _table['en']![key] ?? key;
    args.forEach((k, v) => value = value.replaceAll('{$k}', v));
    return d(value);
  }

  /// A numeral the user will read: Latin digits 0-9 in every language,
  /// Arabic included (owner rule 2026-12-15).
  String d(String value) => latinDigits(value);

  /// Weeks in a plan are named, not numbered: الأسبوع الأول, الثاني ... الثامن.
  /// A bare ١ at heading size is a vertical stroke the same shape as the alef
  /// in الأسبوع, so the card reads الأسبوع ا while its own body text says
  /// الأسبوع الأول in words.
  String weekTitle(int n) {
    if (code != 'ar') return 'Week $n';
    const ordinals = [
      'الأول', 'الثاني', 'الثالث', 'الرابع',
      'الخامس', 'السادس', 'السابع', 'الثامن',
    ];
    final i = (n - 1).clamp(0, ordinals.length - 1);
    return 'الأسبوع ${ordinals[i]}';
  }

  /// The Arabic table, for the guard test that keeps Arabic-Indic digits out.
  static Map<String, String> get arabicTable => _table['ar']!;

  /// Just the unit word, for screens that show the number separately.
  String minutesUnit(int n) {
    if (code != 'ar') return t('minutesUnit');
    return (n >= 3 && n <= 10) ? 'دقائق' : 'دقيقة';
  }

  /// The Arabic form a count takes, as the language defines it.
  ///
  /// Arabic is not two forms with an exception: zero, one, two, a few (3 to 10),
  /// many (11 to 99) and everything else each have their own noun shape. English
  /// has one and other.
  static String _arabicForm(int n) {
    if (n == 0) return 'zero';
    if (n == 1) return 'one';
    if (n == 2) return 'two';
    final rest = n % 100;
    if (rest >= 3 && rest <= 10) return 'few';
    if (rest >= 11 && rest <= 99) return 'many';
    return 'other';
  }

  /// A count with its noun, in the forms the language actually uses.
  ///
  /// Rows are looked up as `<key>_<form>`; a key with no row for a form falls
  /// back to the plain key, so a string that never needs the distinction stays
  /// one row. Everything that counts something a person reads goes through
  /// here: "1 walks" is not a translation problem, it is a missing form.
  String plural(String key, int n, [Map<String, String> args = const {}]) {
    final form = code == 'ar' ? _arabicForm(n) : (n == 1 ? 'one' : 'other');
    final table = _table[code] ?? _table['en']!;
    final candidate = '${key}_$form';
    return t(table.containsKey(candidate) ? candidate : key,
        {...args, 'n': '$n'});
  }

  /// The two numbers on a plan card, each with its own noun form.
  String planMeta(int weeks, int walks) =>
      '${plural('weeksNoun', weeks)} · ${plural('walksNoun', walks)}';

  /// Arabic needs the plural form for 3-10 ("7 دقائق", "20 دقيقة"), the
  /// dual for two, and the singular for one.
  String minutes(int n) {
    if (code != 'ar') return t('minutes', {'n': '$n'});
    if (n == 1) return 'دقيقة واحدة';
    if (n == 2) return 'دقيقتان';
    final unit = (n >= 3 && n <= 10) ? 'دقائق' : 'دقيقة';
    return d('$n $unit');
  }

  /// One row of the plan: how long the walk is, then what it is.
  ///
  /// The number never stands alone. In Almarai ٥ is a ring with a dot in it
  /// and ٠ is a bare diamond dot, so a row that read "٥ · أول خطوة" was read
  /// as a zero-minute walk even though the bytes were right. A numeral
  /// followed by its noun cannot be mistaken for another numeral, and it says
  /// what the number means.
  String planRow(int n, String title) => '${minutes(n)} · $title';

  /// Every key any locale table carries, for the font-coverage test: a string
  /// the tables can answer has to be drawable in the faces the app ships.
  static Iterable<String> get debugKeys =>
      _table.values.expand((m) => m.keys).toSet();

  static const Map<String, Map<String, String>> _table = {
    'en': {
      'appName': 'Walking Plan',
      'tabToday': 'Today',
      'tabPlan': 'Plan',
      'tabSettings': 'Settings',
      'pressBackAgain': 'Press back again to exit',
      'back': 'Back',
      'next': 'Next',
      'cancel': 'Cancel',
      'ok': 'OK',
      'retry': 'Retry',
      'close': 'Close',
      // onboarding
      'welcomeTitle': 'Today\'s walk, one step at a time',
      'welcomeSub': 'Pick a level, and the app tells you today\'s walk and for how long. No counting, no numbers about your body.',
      'welcomeB1': 'One walk per day, written out for you',
      'welcomeB2': 'A timer that tells you when to stop',
      'welcomeB3': 'Missed a week? You pick up where you left off',
      'onboardingDone': 'Choose my level',
      'chooseLevelTitle': 'Where are you starting?',
      'chooseLevelSub': 'Pick the one that sounds like you. You can change it later.',
      'levelStart': 'Start this plan',
      'planMeta': '{weeks} weeks · {days} walks',
      // today
      'todayKicker': 'Today\'s walk',
      'historyTitle': 'Last 14 days',
      'historyDays': 'Days walked: {n}',
      'historyDone': 'walked',
      'historyNone': 'no walk',
      'historyToday': 'today',
      'minutes': '{n} min',
      'minutesUnit': 'min',
      'paceEasy': 'easy pace',
      'paceSteady': 'steady pace',
      'whyTitle': 'Why this walk',
      'startWalk': 'Start the walk',
      'cantGoOut': 'I can\'t go outside today',
      'indoorInstead': 'Do it indoors instead',
      'outdoorTitle': 'Outside',
      'indoorTitle': 'Indoors',
      'seePlan': 'See the whole plan',
      'walkN': 'Walk {d}',
      'missedTitle': 'Welcome back',
      'missedBody': 'It has been {n} days since your last walk. You do not start over: pick up where you stopped, or step back one week if you want an easier return.',
      'pickUp': 'Pick up where I stopped',
      'stepBack': 'Step back one week',
      'planDoneTitle': 'You finished the plan',
      'planDoneBody': 'That is every walk in this plan. Keep the walks you liked, or start another level.',
      'chooseAnotherLevel': 'Choose another level',
      'doneTodayTitle': 'Done for today',
      'doneTodayBody': 'Your next walk is waiting when you are ready.',
      'nextWalk': 'Next walk: {n} minutes',
      // walk
      'walkTarget': 'Walk for {n} minutes',
      'walkRemaining': '{n} left',
      'walkPause': 'Pause',
      'walkResume': 'Resume',
      'walkFinish': 'Finish',
      'walkStopEarly': 'Stop early',
      'walkDoneTitle': 'That\'s it',
      'walkDoneBody': 'You walked {n} minutes. Same time when you are ready.',
      'walkKeepGoing': 'Keep going a little',
      'walkNow': 'Walking now',
      'walkPaused': 'Paused',
      'walkStopAsk': 'Finish this walk now? The minutes you already walked still count.',
      'walkStopConfirm': 'Finish the walk',
      // plan
      'planTitle': 'The plan',
      'planWeek': 'Week {n}',
      'planWalkCount': '{n} walks',
      'planCurrent': 'You are here',
      'planCompleted': 'Done',
      'planChangeLevel': 'Change level',
      // disclaimer
      'disclaimerTitle': 'Before you start',
      'disclaimerBody': 'This app gives a walking plan, not medical advice. It does not diagnose anything, treat anything, or promise any change in weight or body. Nothing here counts calories or measures your body.\n\nIf you have a heart condition, high blood pressure, diabetes, joint or back problems, you are pregnant, or you have not been active for a long time, check with a doctor before you start.\n\nStop and rest if you feel chest pain, dizziness, or unusual shortness of breath, and seek medical help.',
      'disclaimerAccept': 'I understand',
      // settings
      'settingsTitle': 'Settings',
      'settingsTheme': 'Appearance',
      'themeSystem': 'System',
      'themeLight': 'Light',
      'themeDark': 'Dark',
      'settingsLanguage': 'Language',
      'langSystem': 'Device language',
      'settingsAbout': 'About & health note',
      'settingsPrivacy': 'Privacy',
      'settingsPrivacyBody': 'Your plan and progress stay on this device. No account. Ads (Google AdMob) and the optional one-time purchase (RevenueCat and your store) are the only network services. Unlocking removes all ads.',
      'settingsReset': 'Reset everything',
      'settingsResetConfirm': 'This clears your plan, your progress and your settings on this device. Continue?',
      'settingsResetYes': 'Reset',
      'developedBy': 'Developed by RoidNet',
      'website': 'Website',
      'contactWhatsapp': 'Contact us on WhatsApp',
      'share': 'Share the app',
      'rate': 'Rate the app',
      'changeLevel': 'Change level',
      'totalWalks': '{n} walks done',
      'totalWalks_one': '1 walk done',
      'totalWalks_other': '{n} walks done',
      'planWalkCount_one': '1 walk',
      'planWalkCount_other': '{n} walks',
      'weeksNoun_one': '1 week',
      'weeksNoun_other': '{n} weeks',
      'walksNoun_one': '1 walk',
      'walksNoun_other': '{n} walks',
      // paywall
      'paywallTitle': 'Unlock every walk',
      'paywallSub': 'The first part of every plan is free. One payment opens all of it, including the {a}-week and {b}-week plans, day by day.',
      'paywallB1': 'Every day of all three plans, unlocked',
      'paywallB2': 'Indoor and outdoor version for every walk',
      'paywallB3': 'Remove all ads, one payment, no subscription',
      'paywallCta': 'Unlock all plans',
      'paywallUnavailable': 'The unlock is not available right now. Your free walks stay open; try again in a moment.',
      'paywallRestore': 'Restore purchase',
      'paywallNotNow': 'Not now',
      'paywallLegal': 'One-time purchase. Charged to your store account, no renewal.',
      'paywallThanks': 'Unlocked. Thank you!',
      'purchaseFailed': 'The purchase did not complete. You were not charged.',
      'lockedTitle': 'This walk is locked',
      'lockedBody': 'You have reached the end of the free part of this plan. Watch a short ad to open one more day, or unlock everything with one payment.',
      'unlockCta': 'See the unlock',
      'lockedTag': 'Locked',
      'freeTag': 'Free',
      'freeLockedCount': '{free} free · {locked} locked',
      'allUnlocked': 'All {n} walks unlocked',
      'watchAdUnlockDay': 'Watch an ad, open 1 more day',
      'adNotAvailable': 'No ad is available right now. Nothing was unlocked; try again in a moment.',
      'dayUnlocked': 'One more day is open. Enjoy your walk!',
      'adLabel': 'Ad',
      'discountTitle': 'Wait — a smaller price for you',
      'discountSub': 'One payment opens every walk and removes all ads. This lower price is only on this screen.',
      'discountCta': 'Unlock everything',
      'discountNotNow': 'Continue with the free walks',
      'rewardedEntryTitle': 'Open 1 more day free',
      'rewardedEntryBody': 'Watch a short ad and the next locked day opens. No payment.',
      'adLoading': 'Loading the ad…',
      'todayProgress': '{done} of {total} walks done',
      'pathFree': 'Free',
      'pathDone': 'Done',
      'walkSceneCaption': 'Sun, path, steps — one walk today',
      'privacyPolicy': 'Privacy Policy',
      'termsOfUse': 'Terms of Use (EULA)',
      'contactPhone': 'Contact us',
    },
    'ar': {
      'appName': 'خطة المشي',
      'tabToday': 'اليوم',
      'tabPlan': 'الخطة',
      'tabSettings': 'الإعدادات',
      'pressBackAgain': 'اضغط رجوع مرة أخرى للخروج',
      'back': 'رجوع',
      'next': 'التالي',
      'cancel': 'إلغاء',
      'ok': 'حسنًا',
      'retry': 'إعادة المحاولة',
      'close': 'إغلاق',
      'welcomeTitle': 'مشية اليوم، خطوة بخطوة',
      'welcomeSub': 'اختر مستواك، ويخبرك التطبيق بمشية اليوم ومدتها. بلا حساب سعرات، وبلا أرقام عن جسمك.',
      'welcomeB1': 'مشية واحدة كل يوم، مكتوبة لك',
      'welcomeB2': 'مؤقت يخبرك متى تتوقف',
      'welcomeB3': 'فوّت أسبوعًا؟ تكمل من حيث توقفت',
      'onboardingDone': 'اختر مستواي',
      'chooseLevelTitle': 'من أين تبدأ؟',
      'chooseLevelSub': 'اختر ما يشبهك. يمكنك تغييره لاحقًا.',
      'levelStart': 'ابدأ هذه الخطة',
      'planMeta': '{weeks} أسابيع · {days} مشية',
      'todayKicker': 'مشية اليوم',
      'historyTitle': 'آخر 14 يومًا',
      'historyDays': 'أيام فيها مشي: {n}',
      'historyDone': 'يوم فيه مشي',
      'historyNone': 'يوم بلا مشي',
      'historyToday': 'اليوم',
      'minutes': '{n} دقيقة',
      'minutesUnit': 'دقيقة',
      'paceEasy': 'سرعة سهلة',
      'paceSteady': 'سرعة ثابتة',
      'whyTitle': 'لماذا هذه المشية',
      'startWalk': 'ابدأ المشي',
      'cantGoOut': 'لا أستطيع الخروج اليوم',
      'indoorInstead': 'افعلها في الداخل',
      'outdoorTitle': 'في الخارج',
      'indoorTitle': 'في الداخل',
      'seePlan': 'شاهد الخطة كاملة',
      'walkN': 'المشية {d}',
      'missedTitle': 'أهلًا بعودتك',
      'missedBody': 'مرّ {n} يومًا منذ مشيتك الأخيرة. لا تبدأ من الصفر: أكمل من حيث توقفت، أو ارجع أسبوعًا واحدًا إن أردت عودة أسهل.',
      'pickUp': 'أكمل من حيث توقفت',
      'stepBack': 'ارجع أسبوعًا واحدًا',
      'planDoneTitle': 'أنهيت الخطة',
      'planDoneBody': 'هذه كل مشيات هذه الخطة. حافظ على المشيات التي أحببتها، أو ابدأ مستوى آخر.',
      'chooseAnotherLevel': 'اختر مستوى آخر',
      'doneTodayTitle': 'انتهى اليوم',
      'doneTodayBody': 'مشيتك القادمة تنتظرك عندما تكون جاهزًا.',
      'nextWalk': 'المشية القادمة: {n} دقيقة',
      'walkTarget': 'امشِ {n} دقيقة',
      'walkRemaining': 'بقي {n}',
      'walkPause': 'إيقاف مؤقت',
      'walkResume': 'متابعة',
      'walkFinish': 'إنهاء',
      'walkStopEarly': 'توقف مبكرًا',
      'walkDoneTitle': 'هذا كل شيء',
      'walkDoneBody': 'مشيت {n} دقيقة. في المرة القادمة حين تكون جاهزًا.',
      'walkKeepGoing': 'أكمل قليلًا',
      'walkNow': 'تمشي الآن',
      'walkPaused': 'متوقف مؤقتًا',
      'walkStopAsk': 'هل تريد إنهاء المشية الآن؟ الدقائق التي مشيتها تُحسب لك.',
      'walkStopConfirm': 'أنهِ المشية',
      'planTitle': 'الخطة',
      'planWeek': 'الأسبوع {n}',
      'planWalkCount': '{n} مشيات',
      'planCurrent': 'أنت هنا',
      'planCompleted': 'تم',
      'planChangeLevel': 'تغيير المستوى',
      'disclaimerTitle': 'قبل أن تبدأ',
      'disclaimerBody': 'هذا التطبيق يقدّم خطة مشي، وليس نصيحة طبية. لا يشخّص شيئًا ولا يعالج شيئًا ولا يَعِد بأي تغيّر في الوزن أو الجسم. لا شيء هنا يحسب السعرات أو يقيس جسمك.\n\nإن كان لديك مرض في القلب أو ضغط مرتفع أو سكري أو مشاكل في المفاصل أو الظهر، أو كنت حاملًا، أو لم تكن نشيطًا منذ مدة طويلة، فاستشر طبيبًا قبل أن تبدأ.\n\nتوقف واسترح إن شعرت بألم في الصدر أو دوخة أو ضيق نفس غير معتاد، واطلب المساعدة الطبية.',
      'disclaimerAccept': 'فهمت',
      'settingsTitle': 'الإعدادات',
      'settingsTheme': 'المظهر',
      'themeSystem': 'النظام',
      'themeLight': 'فاتح',
      'themeDark': 'داكن',
      'settingsLanguage': 'اللغة',
      'langSystem': 'لغة الجهاز',
      'settingsAbout': 'حول التطبيق وملاحظة صحية',
      'settingsPrivacy': 'الخصوصية',
      'settingsPrivacyBody': 'خطتك وتقدمك يبقيان على جهازك. لا حساب. الإعلانات (Google AdMob) والشراء الاختياري بدفعة واحدة (RevenueCat ومتجرك) هما خدمتا الشبكة الوحيدتان. الفتح يزيل كل الإعلانات.',
      'settingsReset': 'إعادة ضبط كل شيء',
      'settingsResetConfirm': 'سيمسح هذا خطتك وتقدمك وإعداداتك على هذا الجهاز. متابعة؟',
      'settingsResetYes': 'إعادة ضبط',
      'developedBy': 'تطوير RoidNet',
      'website': 'الموقع',
      'contactWhatsapp': 'تواصل معنا عبر واتساب',
      'share': 'شارك التطبيق',
      'rate': 'قيّم التطبيق',
      'changeLevel': 'تغيير المستوى',
      'totalWalks': '{n} مشية منجزة',
      'totalWalks_zero': 'لا مشيات بعد',
      'totalWalks_one': 'مشية واحدة',
      'totalWalks_two': 'مشيتان',
      'totalWalks_few': '{n} مشيات',
      'totalWalks_many': '{n} مشية منجزة',
      'totalWalks_other': '{n} مشية منجزة',
      'planWalkCount_zero': 'لا مشيات',
      'planWalkCount_one': 'مشية واحدة',
      'planWalkCount_two': 'مشيتان',
      'planWalkCount_few': '{n} مشيات',
      'planWalkCount_many': '{n} مشية',
      'planWalkCount_other': '{n} مشية',
      'weeksNoun_zero': 'لا أسابيع',
      'weeksNoun_one': 'أسبوع واحد',
      'weeksNoun_two': 'أسبوعان',
      'weeksNoun_few': '{n} أسابيع',
      'weeksNoun_many': '{n} أسبوعًا',
      'weeksNoun_other': '{n} أسبوع',
      'walksNoun_zero': 'لا مشيات',
      'walksNoun_one': 'مشية واحدة',
      'walksNoun_two': 'مشيتان',
      'walksNoun_few': '{n} مشيات',
      'walksNoun_many': '{n} مشية',
      'walksNoun_other': '{n} مشية',
      'paywallTitle': 'افتح كل المشيات',
      'paywallSub': 'الجزء الأول من كل خطة مجاني. دفعة واحدة تفتح كل شيء، بما فيه خطتا {a} أسابيع و{b} أسابيع، يومًا بيوم.',
      'paywallB1': 'كل أيام الخطط الثلاث مفتوحة',
      'paywallB2': 'نسخة داخلية وخارجية لكل مشية',
      'paywallB3': 'إزالة كل الإعلانات، دفعة واحدة، بلا اشتراك',
      'paywallCta': 'افتح كل الخطط',
      'paywallUnavailable': 'الفتح غير متاح الآن. مشياتك المجانية تبقى مفتوحة؛ حاول مجددًا بعد قليل.',
      'paywallRestore': 'استعادة الشراء',
      'paywallNotNow': 'ليس الآن',
      'paywallLegal': 'عملية شراء واحدة. يُخصم المبلغ من حساب المتجر، بلا تجديد.',
      'paywallThanks': 'تم الفتح. شكرًا لك!',
      'purchaseFailed': 'لم يكتمل الشراء. لم يُخصم أي مبلغ.',
      'lockedTitle': 'هذه المشية مقفلة',
      'lockedBody': 'وصلت إلى نهاية الجزء المجاني من هذه الخطة. شاهد إعلانًا قصيرًا لفتح يوم إضافي، أو افتح كل شيء بدفعة واحدة.',
      'unlockCta': 'شاهد الفتح',
      'lockedTag': 'مقفلة',
      'freeTag': 'مجانية',
      'freeLockedCount': '{free} مجانية · {locked} مقفلة',
      'allUnlocked': 'كل المشيات مفتوحة ({n})',
      'watchAdUnlockDay': 'شاهد إعلانًا وافتح يومًا إضافيًا',
      'adNotAvailable': 'لا يوجد إعلان متاح الآن. لم يُفتح شيء؛ حاول مجددًا بعد قليل.',
      'dayUnlocked': 'فُتح يوم إضافي. استمتع بمشيتك!',
      'adLabel': 'إعلان',
      'discountTitle': 'انتظر — سعر أقل لك',
      'discountSub': 'دفعة واحدة تفتح كل المشيات وتزيل كل الإعلانات. هذا السعر الأقل في هذه الشاشة فقط.',
      'discountCta': 'افتح كل شيء',
      'discountNotNow': 'تابع بالمشيات المجانية',
      'rewardedEntryTitle': 'افتح يومًا إضافيًا مجانًا',
      'rewardedEntryBody': 'شاهد إعلانًا قصيرًا فيُفتح اليوم المقفل التالي. بلا دفع.',
      'adLoading': 'جارٍ تحميل الإعلان…',
      'todayProgress': 'أنجزت {done} من {total} مشية',
      'pathFree': 'مجانية',
      'pathDone': 'تم',
      'walkSceneCaption': 'شمس وطريق وخطوات — مشية واحدة اليوم',
      'privacyPolicy': 'سياسة الخصوصية',
      'termsOfUse': 'شروط الاستخدام (EULA)',
      'contactPhone': 'تواصل معنا',
    },
  };
}

/// Content that comes from the plan data rather than the string table. It
/// reaches the screen through the same digit rule, because a number in a
/// sentence is a number whatever file it came from.
String trData(BuildContext context, String raw) => Strings.of(context).d(raw);

extension Tr on BuildContext {
  String tr(String key, [Map<String, String> args = const {}]) =>
      Strings.of(this).t(key, args);

  /// A count with its noun. See [Strings.plural].
  String plural(String key, int n, [Map<String, String> args = const {}]) =>
      Strings.of(this).plural(key, n, args);
}
