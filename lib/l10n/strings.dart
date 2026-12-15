/// نصوص مُبصر — نسخة جهات الاتصال فقط.
///
/// كل ما يُنطق صوتياً بالعربية الفصحى وبالتشكيل الكامل، حتى ينطق
/// محرك الكلام الألفاظ نطقاً صحيحاً: «تَحَدَّثْ»، «نَعَمْ أَمْ لَا»،
/// «حَسَنًا، سَأَتَّصِلُ». لا عامية في الكلام المنطوق أبداً؛ العامية
/// مقبولة في الإدخال فقط (انظر command_parser). نص الشاشة فصيح أيضاً،
/// وتشكيله اختياري حتى يبقى سهل القراءة. أسماء الأشخاص والشركات
/// بيانات مستخدم تبقى كما هي.
class Strings {
  const Strings();

  String get appName => 'مُبصر';
  String get appSubtitle => 'ابحث في جهات الاتصال واتصل';

  String get tapToTalk => 'ابحث في جهات الاتصال واتصل';
  String get listening => 'تَحَدَّثْ، أَسْتَمِعُ إِلَيْكَ...';
  String get speaking => 'أَتَحَدَّثُ...';
  String get iHeard => 'سَمِعْتُ: ';
  String get didNotHear =>
      'لَمْ أَسْمَعْكَ بِوُضُوحٍ. تَحَدَّثْ مَرَّةً أُخْرَى.';
  String get sttUnavailable =>
      'التَّعَرُّفُ عَلَى الْكَلَامِ غَيْرُ مُتَاحٍ عَلَى هَذَا الْهَاتِفِ. '
      'تَأَكَّدْ مِنَ اتِّصَالِكَ بِالْإِنْتَرْنِتِ وَمِنْ وُجُودِ تَطْبِيقِ جُوجِلَ.';
  String get micDenied => 'إِذْنُ الْمِيكْرُوفُونِ غَيْرُ مُتَاحٍ. '
      'يَجِبُ أَنْ تَسْمَحَ لِلتَّطْبِيقِ بِاسْتِخْدَامِ الْمِيكْرُوفُونِ.';

  /// تحية الفتح بنفس كلمات محمد، مشكّلة تشكيلاً كاملاً —
  /// بعدها يبدأ الاستماع مباشرة.
  String get welcome =>
      'السَّلَامُ عَلَيْكُمْ وَرَحْمَةُ اللهِ وَبَرَكَاتُهُ، أَنَا مُسَاعِدُكَ، جَاهِزٌ';

  String get contactsPermissionNeeded =>
      'جِهَاتُ الِاتِّصَالِ غَيْرُ مُتَاحَةٍ. '
      'اِضْغَطْ أَيْقُونَةَ الْإِعْدَادَاتِ وَاسْمَحْ لِلتَّطْبِيقِ بِجِهَاتِ الِاتِّصَالِ.';
  String get contactsOnly =>
      'أَنَا أَبْحَثُ فِي جِهَاتِ الِاتِّصَالِ وَأَتَّصِلُ فَقَطْ. قُلِ اسْمَ الشَّخْصِ.';

  /// عنوان الشاشة (بلا تشكيل كامل، لسهولة القراءة).
  String get contactsTitle => 'جهات الاتصال';

  /// العنوان نفسه منطوقاً بالتشكيل الكامل.
  String get contactsTitleSpoken => 'جِهَاتُ الِاتِّصَالِ';
  String get sayContactName =>
      'قُلِ اسْمَ الشَّخْصِ الَّذِي تُرِيدُ الِاتِّصَالَ بِهِ';
  String get noContactFound =>
      'لَمْ أَجِدْ هَذَا الِاسْمَ فِي جِهَاتِ اتِّصَالِكَ';
  String get noContacts => 'لَا تُوجَدُ جِهَاتُ اتِّصَالٍ';
  String get calling => 'حَسَنًا، سَأَتَّصِلُ بِـ';
  String get callFailed => 'لَمْ أَسْتَطِعْ بَدْءَ الْمُكَالَمَةِ';
  String get confirmCall => 'هَلْ أَتَّصِلُ بِـ';
  String get confirmCallHint => '؟ قُلْ: نَعَمْ أَمْ لَا';
  String get callCancelled => 'حَسَنًا، أَلْغَيْتُ الِاتِّصَالَ';
  String get sayYesOrNo => 'قُلْ: نَعَمْ أَمْ لَا';
  String get callPermissionNeeded =>
      'إِذْنُ إِجْرَاءِ الْمُكَالَمَاتِ غَيْرُ مُتَاحٍ. '
      'اِضْغَطْ أَيْقُونَةَ الْإِعْدَادَاتِ وَاسْمَحْ بِإِجْرَاءِ الْمُكَالَمَاتِ.';
  String get chooseLine => 'لَدَيْكَ أَكْثَرُ مِنْ خَطٍّ. ';
  String get sayLineNumber =>
      'قُلْ رَقْمَ الْخَطِّ الَّذِي تُرِيدُهُ، أَوِ اضْغَطْ رَقْمَهُ عَلَى الشَّاشَةِ.';
  String get callEnded => 'اِنْتَهَتِ الْمُكَالَمَةُ، أَنَا جَاهِزٌ. تَحَدَّثْ';
  String get noCallToEnd => 'لَا تُوجَدُ مُكَالَمَةٌ جَارِيَةٌ لِإِنْهَائِهَا';
  String get endCallFailed => 'لَمْ أَسْتَطِعْ إِنْهَاءَ الْمُكَالَمَةِ';
  String get sayNumberOrName => 'قُلِ الرَّقْمَ أَوِ الِاسْمَ';
  String get openedContacts => 'فَتَحْتُ قَائِمَةَ الِاتِّصَالِ';
  String get foundPerson => 'وَجَدْتُ الشَّخْصَ ';
  String get foundMatchingNames =>
      'وَجَدْتُ أَسْمَاءً مُطَابِقَةً لِلْبَحْثِ: ';
  String get searchWhom => 'عَنْ مَنْ أَبْحَثُ؟ تَحَدَّثْ';
  String get continueReading =>
      'قُلْ: أَكْمِلْ، لِلْمُتَابَعَةِ، أَوْ قُلِ الرَّقْمَ أَوِ الِاسْمَ لِلِاتِّصَالِ';
  String get endOfContacts => 'اِنْتَهَتْ قَائِمَةُ الِاتِّصَالِ';

  /// «رَقْمُ وَاحِدٍ» ... «رَقْمُ عَشَرَةٍ» بالتشكيل، حتى لا ينطق
  /// المحرك الرقم المجرد نطقاً خاطئاً أو بلهجة. فوق العشرة يبقى الرقم.
  String spokenNumbered(int number) {
    const words = [
      'وَاحِدٍ',
      'اثْنَيْنِ',
      'ثَلَاثَةٍ',
      'أَرْبَعَةٍ',
      'خَمْسَةٍ',
      'سِتَّةٍ',
      'سَبْعَةٍ',
      'ثَمَانِيَةٍ',
      'تِسْعَةٍ',
      'عَشَرَةٍ',
    ];
    if (number >= 1 && number <= words.length) {
      return 'رَقْمُ ${words[number - 1]}';
    }
    return 'رَقْمُ $number';
  }

  // الإعدادات والأذونات (نص شاشة فصيح).
  String get settingsAndPermissions => 'الإعدادات والأذونات';
  String get contactsPermission => 'جهات الاتصال';
  String get contactsPermissionWhy => 'للبحث عن الأشخاص والاتصال بهم';
  String get microphonePermission => 'الميكروفون';
  String get microphonePermissionWhy => 'لسماع اسم الشخص';
  String get phonePermission => 'إجراء المكالمات';
  String get phonePermissionWhy =>
      'للاتصال مباشرة دون شاشة اتصال، ومعرفة الخطوط عند وجود خطين، وإنهاء المكالمة بالصوت';
  String get installPermission => 'تثبيت التحديثات';
  String get installPermissionWhy => 'للسماح بتثبيت نسخ مُبصر الجديدة';
  String get permissionGranted => 'مسموح';
  String get permissionMissing => 'غير مسموح';
  String get allowNow => 'اسمح الآن';
  String get openAppSettingsLabel => 'افتح إعدادات التطبيق';
  String get volumeShortcut => 'الفتح بزر الصوت';
  String get volumeShortcutWhy =>
      'اضغط زر رفع الصوت ثلاث مرات بسرعة لفتح مُبصر. يجب أن تفعّل مُبصر مرة واحدة من إمكانية الوصول في إعدادات أندرويد.';
  String get openAccessibilitySettings => 'افتح إمكانية الوصول';
  String get closingApp => 'حَسَنًا، سَأُغْلِقُ مُبْصِرًا';
  String get openingSettings => 'فَتَحْتُ الْإِعْدَادَاتِ وَالْأَذُونَاتِ';

  /// قراءة شاشة الإعدادات بصوت عالٍ: كل عنوان وحالته،
  /// بالفصحى والتشكيل الكامل.
  String settingsReadout({
    required bool contacts,
    required bool microphone,
    required bool phone,
    required bool install,
    required bool volumeLaunch,
  }) {
    String allowed(bool ok, {bool feminine = false}) => ok
        ? (feminine ? 'مَسْمُوحٌ بِهَا' : 'مَسْمُوحٌ بِهِ')
        : (feminine ? 'تَحْتَاجُ إِلَى إِذْنٍ' : 'يَحْتَاجُ إِلَى إِذْنٍ');
    return 'الْإِعْدَادَاتُ وَالْأَذُونَاتُ. '
        'جِهَاتُ الِاتِّصَالِ: ${allowed(contacts, feminine: true)}. '
        'الْمِيكْرُوفُونُ: ${allowed(microphone)}. '
        'إِجْرَاءُ الْمُكَالَمَاتِ: ${allowed(phone)}. '
        'تَثْبِيتُ التَّحْدِيثَاتِ: ${allowed(install)}. '
        'الْفَتْحُ بِزِرِّ الصَّوْتِ: '
        '${volumeLaunch ? 'مُفَعَّلٌ' : 'يَحْتَاجُ إِلَى تَفْعِيلٍ'}.';
  }

  // التحديث: الزر لا يظهر أصلاً إلا بعد تأكيد نسخة أحدث منشورة.
  String get updateProgram => 'تحديث البرنامج';
  String get updateAvailable =>
      'يُوجَدُ تَحْدِيثٌ جَدِيدٌ. اِضْغَطْ زِرَّ تَحْدِيثِ الْبَرْنَامَجِ لِتَنْزِيلِهِ.';
  String get updateDownloadFailed =>
      'فَشِلَ تَنْزِيلُ التَّحْدِيثِ. تَأَكَّدْ مِنَ الْإِنْتَرْنِتِ وَحَاوِلْ مَرَّةً أُخْرَى.';
  String get updateInstallerOpened =>
      'اِنْتَهَى التَّنْزِيلُ وَفَتَحْتُ شَاشَةَ التَّثْبِيتِ. '
      'اِضْغَطْ تَثْبِيتَ لِإِكْمَالِ التَّحْدِيثِ.';
  String get allowInstallUnknown =>
      'يَجِبُ أَنْ تَسْمَحَ لِمُبْصِرٍ بِالتَّثْبِيتِ مِنْ مَصَادِرَ غَيْرِ مَعْرُوفَةٍ '
      'مِنَ الْإِعْدَادَاتِ الَّتِي فُتِحَتْ، ثُمَّ عُدْ وَاضْغَطْ زِرَّ التَّحْدِيثِ مَرَّةً أُخْرَى.';
  String get downloadingUpdate => 'جَارٍ تَنْزِيلُ التَّحْدِيثِ';

  /// كل ما يمكن أن يُنطق، لفحص الاختبارات: فصحى وتشكيل، بلا عامية.
  List<String> get allSpoken => [
        listening,
        speaking,
        didNotHear,
        sttUnavailable,
        micDenied,
        welcome,
        contactsPermissionNeeded,
        contactsOnly,
        contactsTitleSpoken,
        sayContactName,
        noContactFound,
        noContacts,
        calling,
        callFailed,
        confirmCall,
        confirmCallHint,
        callCancelled,
        sayYesOrNo,
        callPermissionNeeded,
        chooseLine,
        sayLineNumber,
        callEnded,
        noCallToEnd,
        endCallFailed,
        sayNumberOrName,
        openedContacts,
        foundPerson,
        foundMatchingNames,
        searchWhom,
        continueReading,
        endOfContacts,
        closingApp,
        openingSettings,
        updateAvailable,
        updateDownloadFailed,
        updateInstallerOpened,
        allowInstallUnknown,
        downloadingUpdate,
        for (var i = 1; i <= 10; i++) spokenNumbered(i),
        settingsReadout(
          contacts: true,
          microphone: false,
          phone: true,
          install: false,
          volumeLaunch: true,
        ),
        settingsReadout(
          contacts: false,
          microphone: true,
          phone: false,
          install: true,
          volumeLaunch: false,
        ),
      ];
}
