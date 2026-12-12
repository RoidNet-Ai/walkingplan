/// One day of a plan: the walk itself, with an indoor alternative and the
/// single line that explains why the plan asks for it.
class PlanDay {
  const PlanDay({
    required this.index,
    required this.minutes,
    required this.pace,
    required this.titleEn,
    required this.titleAr,
    required this.whyEn,
    required this.whyAr,
    required this.outdoorEn,
    required this.outdoorAr,
    required this.indoorEn,
    required this.indoorAr,
  });

  final int index; // 1-based day number inside the week
  final int minutes;
  final String pace; // easy | steady
  final String titleEn;
  final String titleAr;
  final String whyEn;
  final String whyAr;
  final String outdoorEn;
  final String outdoorAr;
  final String indoorEn;
  final String indoorAr;

  String title(String code) => code == 'ar' ? titleAr : titleEn;
  String why(String code) => code == 'ar' ? whyAr : whyEn;
  String outdoor(String code) => code == 'ar' ? outdoorAr : outdoorEn;
  String indoor(String code) => code == 'ar' ? indoorAr : indoorEn;

  factory PlanDay.fromJson(Map<String, dynamic> j) => PlanDay(
        index: j['i'] as int,
        minutes: j['min'] as int,
        pace: j['pace'] as String,
        titleEn: j['titleEn'] as String,
        titleAr: j['titleAr'] as String,
        whyEn: j['whyEn'] as String,
        whyAr: j['whyAr'] as String,
        outdoorEn: j['outdoorEn'] as String,
        outdoorAr: j['outdoorAr'] as String,
        indoorEn: j['indoorEn'] as String,
        indoorAr: j['indoorAr'] as String,
      );
}

class PlanWeek {
  const PlanWeek({required this.number, required this.focusEn, required this.focusAr, required this.days});

  final int number;
  final String focusEn;
  final String focusAr;
  final List<PlanDay> days;

  String focus(String code) => code == 'ar' ? focusAr : focusEn;

  factory PlanWeek.fromJson(Map<String, dynamic> j) => PlanWeek(
        number: j['n'] as int,
        focusEn: j['focusEn'] as String,
        focusAr: j['focusAr'] as String,
        days: (j['days'] as List).map((d) => PlanDay.fromJson(d as Map<String, dynamic>)).toList(),
      );
}

class PlanLevel {
  const PlanLevel({
    required this.id,
    required this.nameEn,
    required this.nameAr,
    required this.summaryEn,
    required this.summaryAr,
    required this.weeks,
  });

  final String id;
  final String nameEn;
  final String nameAr;
  final String summaryEn;
  final String summaryAr;
  final List<PlanWeek> weeks;

  String name(String code) => code == 'ar' ? nameAr : nameEn;
  String summary(String code) => code == 'ar' ? summaryAr : summaryEn;
  int get totalDays => weeks.fold(0, (a, w) => a + w.days.length);

  /// Flat list of (week, day) in plan order.
  List<PlanSlot> get slots => [
        for (final w in weeks)
          for (final d in w.days) PlanSlot(week: w, day: d),
      ];

  factory PlanLevel.fromJson(Map<String, dynamic> j) => PlanLevel(
        id: j['id'] as String,
        nameEn: j['nameEn'] as String,
        nameAr: j['nameAr'] as String,
        summaryEn: j['summaryEn'] as String,
        summaryAr: j['summaryAr'] as String,
        weeks: (j['weeks'] as List).map((w) => PlanWeek.fromJson(w as Map<String, dynamic>)).toList(),
      );
}

class PlanSlot {
  const PlanSlot({required this.week, required this.day});
  final PlanWeek week;
  final PlanDay day;
}
