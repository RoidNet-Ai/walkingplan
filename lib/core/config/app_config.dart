/// Central app configuration. All app-wide values flow through here;
/// nothing is hardcoded in widgets.
class AppConfig {
  AppConfig._();

  // Identity
  static const String packageName = 'com.roidnet.walkingplan';
  static const String packageSuffix = 'walkingplan';
  static const String appNameEn = 'Walking Plan';
  static const String appNameAr = 'خطة المشي';
  static const String developerName = 'RoidNet';

  /// Health app: the disclaimer screen is required before first use.
  static const bool isHealthApp = true;
  static const bool isReligiousApp = false;
  static const String feedbackCollection = 'feedback';

  // Links (all external links carry UTM tracking).
  static String get website =>
      'https://roidnet.com/?utm_source=$packageSuffix';
  static String get playStoreUrl =>
      'https://play.google.com/store/apps/details?id=$packageName&utm_source=$packageSuffix';
  static String get privacyPolicyUrl =>
      'https://roidnet.com/links/app-privacy.html?utm_source=$packageSuffix';
  static String get termsOfUseUrl =>
      'https://roidnet.com/links/app-terms.html?utm_source=$packageSuffix';
  static String get iqraUrl =>
      'https://roidnet.com/links/iqra.html?utm_source=$packageSuffix';
  static String get ourAppsUrl =>
      'https://roidnet.com/links/apps.html?utm_source=$packageSuffix';
  static String get whatsappChannelUrl =>
      'https://roidnet.com/l/wa-channel/?utm_source=$packageSuffix';
  /// In-app contact: WhatsApp button only, on the owner's Syrian number.
  /// The number is never displayed as text in the UI (owner rule 2026-12-15).
  static String get whatsapp => 'https://wa.me/$whatsappNumber';
  static const String roidnetUrl = 'https://roidnet.com/';
  static const String supportEmail = 'info@roidnet.com';
  static const String whatsappNumber = '963933025098';

  static String getWhatsappUrl(String languageCode) {
    final isArabic = languageCode == 'ar';
    final appName = isArabic ? appNameAr : appNameEn;
    final message = isArabic
        ? 'السلام عليكم، أرغب بتطوير تطبيق خاص بي، وأود الاستفسار عن التفاصيل والتكلفة. وصلت إليكم من تطبيق $appName.'
        : 'Hello, I would like to develop my own app and ask about the details and cost. I found you through the $appName app.';
    return 'https://wa.me/$whatsappNumber?text=${Uri.encodeComponent(message)}';
  }
}
