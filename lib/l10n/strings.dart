/// نصوص مُبصر — نسخة جهات الاتصال فقط، بالعربية.
/// لا توجد خيارات لغة أو أوامر أخرى في هذه النسخة.
class Strings {
  const Strings();

  String get appName => 'مُبصر';
  String get appSubtitle => 'ابحث في جهات الاتصال واتصل';

  String get tapToTalk => 'ابحث في جهات الاتصال واتصل';
  String get listening => 'أستمع إليك...';
  String get speaking => 'أتحدث...';
  String get iHeard => 'سمعت: ';
  String get didNotHear => 'لم أسمعك بوضوح، حاول مرة أخرى';
  String get sttUnavailable =>
      'التعرف على الكلام غير متاح على هذا الهاتف. تأكد من اتصال الإنترنت ومن وجود تطبيق جوجل.';
  String get micDenied =>
      'إذن الميكروفون مش متاح. لازم تسمح للتطبيق باستخدام الميكروفون.';

  /// تحية الفتح بالضبط كما طلبها محمد — بعدها يبدأ الاستماع مباشرة.
  String get welcome => 'السلام عليكم ورحمة الله وبركاته، أنا مساعدك، جاهز';

  String get contactsPermissionNeeded =>
      'جهات الاتصال مش متاحة. لازم تسمح للتطبيق بالوصول لجهات الاتصال.';
  String get contactsOnly =>
      'أنا أبحث في جهات الاتصال وأتصل فقط. قل اسم الشخص.';
  String get contactsTitle => 'جهات الاتصال';
  String get sayContactName => 'قل اسم الشخص الذي تريد الاتصال به';
  String get noContactFound => 'لم أجد هذا الاسم في جهات اتصالك';
  String get noContacts => 'لا توجد جهات اتصال';
  String get calling => 'أتصل بـ ';
  String get callFailed => 'لم أستطع بدء المكالمة';
  String get sayNumberOrName => 'قل الرقم أو الاسم';
  String get openedContacts => 'فتحت قائمة الاتصال';
  String get foundPerson => 'وجدت الشخص ';
  String get foundMatchingNames => 'وجدت أسماء مطابقة للبحث: ';
  String get searchWhom => 'ابحث عن مين؟';
  String get continueReading =>
      'قل: كمل، للمتابعة، أو قل الرقم أو الاسم للاتصال';
  String get endOfContacts => 'خلصت قائمة الاتصال';

  // التحديث: تلقائي عند الفتح والرجوع، وزر يدوي واضح أيضاً.
  String get updateProgram => 'تحديث البرنامج';
  String get checkingUpdate => 'جارٍ فحص التحديث...';
  String get programUpToDate => 'البرنامج محدث';
  String get updateCheckFailed =>
      'مش قادر أفحص التحديث دلوقتي. تأكد من الإنترنت وحاول تاني.';
  String get updateAvailable =>
      'فيه نسخة جديدة من مُبصر، هنزلها دلوقتي. بعد التنزيل اضغط تثبيت في شاشة أندرويد.';
  String get updateDownloadFailed =>
      'تنزيل التحديث فشل. تأكد من الإنترنت وحاول تاني.';
  String get updateInstallerOpened =>
      'خلص التنزيل وفتحت شاشة التثبيت. اضغط تثبيت لإكمال التحديث.';
  String get allowInstallUnknown =>
      'لازم تسمح بالتثبيت من مصادر غير معروفة لمُبصر من الإعدادات اللي اتفتحت، وبعدين ارجع للتطبيق وهيكمل التحديث لوحده.';
  String get downloadingUpdate => 'جارٍ تنزيل التحديث';
}
