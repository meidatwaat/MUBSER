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
      'جهات الاتصال مش متاحة. اضغط أيقونة الإعدادات واسمح للتطبيق بجهات الاتصال.';
  String get contactsOnly =>
      'أنا أبحث في جهات الاتصال وأتصل فقط. قل اسم الشخص.';
  String get contactsTitle => 'جهات الاتصال';
  String get sayContactName => 'قل اسم الشخص الذي تريد الاتصال به';
  String get noContactFound => 'لم أجد هذا الاسم في جهات اتصالك';
  String get noContacts => 'لا توجد جهات اتصال';
  String get calling => 'أتصل بـ ';
  String get callFailed => 'لم أستطع بدء المكالمة';
  String get confirmCall => 'أتصل بـ ';
  String get confirmCallHint => '؟ قل أيوه للاتصال، أو لا للإلغاء';
  String get callCancelled => 'تمام، لغيت الاتصال';
  String get sayYesOrNo => 'قل أيوه للاتصال، أو لا للإلغاء';
  String get callPermissionNeeded =>
      'إذن إجراء المكالمات مش متاح. اضغط أيقونة الإعدادات واسمح بإجراء المكالمات.';
  String get chooseLine => 'عندك أكثر من خط. ';
  String get sayLineNumber => 'قل الأول أو الثاني';
  String get callEnded => 'انتهت المكالمة، أنا جاهز';
  String get noCallToEnd => 'مفيش مكالمة شغالة أنهيها';
  String get endCallFailed => 'لم أستطع إنهاء المكالمة';
  String get sayNumberOrName => 'قل الرقم أو الاسم';
  String get openedContacts => 'فتحت قائمة الاتصال';
  String get foundPerson => 'وجدت الشخص ';
  String get foundMatchingNames => 'وجدت أسماء مطابقة للبحث: ';
  String get searchWhom => 'ابحث عن مين؟';
  String get continueReading =>
      'قل: كمل، للمتابعة، أو قل الرقم أو الاسم للاتصال';
  String get endOfContacts => 'خلصت قائمة الاتصال';

  // الإعدادات والأذونات.
  String get settingsAndPermissions => 'الإعدادات والأذونات';
  String get contactsPermission => 'جهات الاتصال';
  String get contactsPermissionWhy => 'للبحث عن الأشخاص والاتصال بهم';
  String get microphonePermission => 'الميكروفون';
  String get microphonePermissionWhy => 'لسماع اسم الشخص';
  String get phonePermission => 'إجراء المكالمات';
  String get phonePermissionWhy =>
      'للاتصال مباشرة بلا شاشة اتصال، ومعرفة الخطوط عند وجود خطين، وإنهاء المكالمة بالصوت';
  String get installPermission => 'تثبيت التحديثات';
  String get installPermissionWhy => 'للسماح بتثبيت نسخ مُبصر الجديدة';
  String get permissionGranted => 'مسموح';
  String get permissionMissing => 'غير مسموح';
  String get allowNow => 'اسمح الآن';
  String get openAppSettingsLabel => 'افتح إعدادات التطبيق';
  String get volumeShortcut => 'الفتح بزر الصوت';
  String get volumeShortcutWhy =>
      'اضغط زر تعلية الصوت ثلاث مرات بسرعة لفتح مُبصر. لازم تفعّل مُبصر مرة واحدة من إمكانية الوصول في إعدادات أندرويد.';
  String get openAccessibilitySettings => 'افتح إمكانية الوصول';
  String get closingApp => 'حاضر، هقفل مبصر';
  String get openingSettings => 'فتحت الإعدادات والأذونات';

  // التحديث: الزر لا يظهر أصلاً إلا بعد تأكيد نسخة أحدث منشورة.
  String get updateProgram => 'تحديث البرنامج';
  String get updateAvailable =>
      'يوجد تحديث جديد. اضغط زر تحديث البرنامج لتنزيله.';
  String get updateDownloadFailed =>
      'تنزيل التحديث فشل. تأكد من الإنترنت وحاول تاني.';
  String get updateInstallerOpened =>
      'خلص التنزيل وفتحت شاشة التثبيت. اضغط تثبيت لإكمال التحديث.';
  String get allowInstallUnknown =>
      'لازم تسمح بالتثبيت من مصادر غير معروفة لمُبصر من الإعدادات اللي اتفتحت، وبعدين ارجع واضغط زر التحديث تاني.';
  String get downloadingUpdate => 'جارٍ تنزيل التحديث';
}
