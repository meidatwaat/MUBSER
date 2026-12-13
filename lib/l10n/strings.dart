/// نصوص واجهة مُبصر — عربي (الأساسية) + إنجليزي.
/// يختار التطبيق اللغة حسب إعدادات المستخدم (الافتراضي: لغة الهاتف).
class Strings {
  final String langCode;
  const Strings(this.langCode);

  bool get isAr => langCode == 'ar';

  String get appName => isAr ? 'مُبصر' : 'MUBSER';
  String get appSubtitle => isAr
      ? 'مساعدك الصوتي في الهاتف'
      : 'Your voice assistant on the phone';

  String get tapToTalk =>
      isAr ? 'المس الشاشة وتحدث' : 'Tap the screen and speak';
  String get listening => isAr ? 'أستمع إليك...' : 'Listening...';
  String get speaking => isAr ? 'أتحدث...' : 'Speaking...';
  String get iHeard => isAr ? 'سمعت: ' : 'I heard: ';
  String get didNotHear => isAr
      ? 'لم أسمعك بوضوح، حاول مرة أخرى'
      : 'I did not hear you clearly, please try again';
  String get sttUnavailable => isAr
      ? 'التعرف على الكلام غير متاح على هذا الهاتف. تأكد من اتصال الإنترنت ومن وجود تطبيق جوجل.'
      : 'Speech recognition is not available on this phone. Check your internet connection and the Google app.';
  String get micDenied => isAr
      ? 'إذن الميكروفون مقفول. افتح إعدادات التطبيق وفعّل الميكروفون، وبعدين ارجع.'
      : 'Microphone permission is off. Open the app settings, enable the microphone, then come back.';
  String get updateAvailable => isAr
      ? 'فيه نسخة جديدة من مُبصر، هنزلها وأثبتها دلوقتي'
      : 'There is a new version of MUBSER. I will download and install it now.';
  String get noUpdateAvailable => isAr
      ? 'التطبيق عندك أحدث نسخة'
      : 'You already have the latest version.';
  String get updateCheckFailed => isAr
      ? 'ما قدرتش أتحقق من التحديث دلوقتي، تأكد من الإنترنت'
      : 'I could not check for updates right now. Please check your internet.';
  String get updateDownloadFailed => isAr
      ? 'التحميل فشل، حاول تاني'
      : 'The download failed, please try again.';
  String get allowInstallUnknown => isAr
      ? 'لازم تسمح بالتثبيت من مصادر غير معروفة لمُبصر من الإعدادات اللي اتفتحت، وبعدين ارجع للتطبيق وهيحدّث نفسه لوحده.'
      : 'Please allow installing from unknown sources for MUBSER in the settings that just opened, then come back to the app and it will update itself.';
  String get downloadingUpdate =>
      isAr ? 'جارٍ تنزيل التحديث' : 'Downloading the update';

  String get welcome => isAr
      ? 'السلام عليكم ورحمة الله وبركاته، أنا مساعدك، جاهز'
      : 'Hello, I am your assistant, ready.';

  /// يُقال عند فتح التطبيق إن كان إذن جهات الاتصال مرفوضاً،
  /// حتى لا تبدو القائمة والاتصال معطّلين دون سبب واضح.
  String get contactsPermissionNeeded => isAr
      ? 'جهات الاتصال مش متاحة — لازم تسمح للتطبيق بالوصول لجهات الاتصال. قل: افتح الإعدادات، وفعّل إذن جهات الاتصال.'
      : 'Contacts are not available — please allow the app to access your contacts. Say: open settings, and enable the contacts permission.';
  String get openingAppSettings =>
      isAr ? 'فتحت إعدادات التطبيق' : 'Opened the app settings';

  String get help => isAr
      ? 'أستطيع أن: أتصل بأي شخص من جهات اتصالك، أفتح قائمة الاتصال وأبحث فيها عن أي اسم، أنهي المكالمة، أقرأ لك آخر رسائل واتساب ورسائله غير المقروءة وأسماء مرسليها، أفتح محادثة واتساب مع أي شخص، أفتح أي تطبيق أو موقع، أشغل أو أطفي الواي فاي والبلوتوث والكشاف، أغير لغتي، وأتكلم أسرع أو أبطأ. فقط قل ما تريد.'
      : 'I can: call anyone from your contacts, open the contacts list and search it by name, end a call, read your latest WhatsApp messages, its unread messages and its senders’ names, open a WhatsApp chat with anyone, open any app or website, turn Wi-Fi, Bluetooth and the flashlight on or off, change my language, and speak faster or slower. Just say what you want.';

  String get mainMenu => isAr
      ? 'ماذا تريد أن أفعل؟'
      : 'What would you like me to do?';

  String get contactsTitle =>
      isAr ? 'جهات الاتصال' : 'Contacts';
  String get sayContactName => isAr
      ? 'قل اسم الشخص الذي تريد الاتصال به'
      : 'Say the name of the person you want to call';
  String get noContactFound => isAr
      ? 'لم أجد هذا الاسم في جهات اتصالك'
      : 'I could not find that name in your contacts';
  String get foundContacts => isAr ? 'وجدت: ' : 'I found: ';
  String get calling => isAr ? 'أتصل بـ ' : 'Calling ';
  String get chooseContact => isAr
      ? 'اختر رقماً: '
      : 'Choose a number: ';
  String get sayNumberOrName => isAr
      ? 'قل الرقم أو الاسم'
      : 'Say the number or the name';
  String get openedContacts =>
      isAr ? 'فتحت قائمة الاتصال' : 'Opened the contacts list';
  String get foundPerson => isAr ? 'وجدت الشخص ' : 'I found ';
  String get foundMatchingNames => isAr
      ? 'وجدت أسماء مطابقة للبحث: '
      : 'I found matching names: ';
  String get searchWhom =>
      isAr ? 'ابحث عن مين؟' : 'Who should I search for?';
  String get callEnded => isAr ? 'أنهيت المكالمة' : 'Call ended';
  String get endCallFailed => isAr
      ? 'لم أستطع إنهاء المكالمة من التطبيق. أنهِها من زر الإنهاء على شاشة المكالمة.'
      : 'I could not end the call from the app. Please end it from the call screen button.';
  String get continueReading =>
      isAr ? 'قل: كمل، للمتابعة' : 'Say: continue, to keep going';

  String get whatsappTitle => isAr ? 'واتساب' : 'WhatsApp';
  String get noWhatsappMessages => isAr
      ? 'لا توجد رسائل واتساب جديدة. تأكد من تفعيل قراءة الإشعارات من الإعدادات.'
      : 'No new WhatsApp messages. Make sure notification reading is enabled in settings.';
  String get readingWhatsapp => isAr
      ? 'أقرأ لك آخر رسائل واتساب: '
      : 'Reading your latest WhatsApp messages: ';
  String get from => isAr ? 'من ' : 'From ';
  String get nextMessage => isAr ? 'قل: التالي، للرسالة التالية' : 'Say: next, for the next message';
  String get openingWhatsapp =>
      isAr ? 'أفتح واتساب' : 'Opening WhatsApp';
  String get whatsappMenu => isAr
      ? 'خيارات واتساب: قل: اقرأ الأسماء، أو اقرأ الرسائل غير المقروءة، أو ابحث عن شخص.'
      : 'WhatsApp options. Say: read the names, read the unread messages, or search for a person.';
  String get whatsappNotInstalled => isAr
      ? 'واتساب غير مثبت على هذا الهاتف'
      : 'WhatsApp is not installed on this phone';
  String get whatsappSenders => isAr ? 'أسماء واتساب: ' : 'WhatsApp names: ';
  String get readingUnreadWhatsapp => isAr
      ? 'أقرأ لك الرسائل غير المقروءة في واتساب: '
      : 'Reading your unread WhatsApp messages: ';
  String get whatsappSearchWhom =>
      isAr ? 'ابحث في واتساب عن مين؟' : 'Who should I search for on WhatsApp?';
  String get openingWhatsappChat =>
      isAr ? 'أفتح محادثة ' : 'Opening the chat with ';
  String get whatsappVoiceNoteHint => isAr
      ? 'سجّل رسالتك الصوتية من زر الميكروفون في واتساب'
      : 'Record your voice message with the microphone button in WhatsApp';

  String get openingApp => isAr ? 'أفتح ' : 'Opening ';
  String get appNotFound => isAr
      ? 'لم أجد هذا التطبيق على الهاتف'
      : 'I could not find this app on the phone';
  String get openingWebsite => isAr ? 'أفتح الموقع ' : 'Opening website ';
  String get searchingWeb => isAr ? 'أبحث في الإنترنت عن ' : 'Searching the web for ';

  String get featureOn => isAr ? 'تم تشغيل ' : 'Turned on ';
  String get featureOff => isAr ? 'تم إيقاف ' : 'Turned off ';
  String get featureUnsupported => isAr
      ? 'هذه الخاصية غير متاحة على هذا الهاتف، سأفتح لك الإعدادات بدلاً من ذلك'
      : 'This feature is not available on this phone, I will open settings instead';
  String get wifi => isAr ? 'الواي فاي' : 'Wi-Fi';
  String get bluetooth => isAr ? 'البلوتوث' : 'Bluetooth';
  String get flashlight => isAr ? 'الكشاف' : 'the flashlight';
  String get mobileData => isAr ? 'بيانات الهاتف' : 'mobile data';
  String get volumeUp => isAr ? 'رفعت صوت الهاتف' : 'Volume up';
  String get volumeDown => isAr ? 'خفضت صوت الهاتف' : 'Volume down';

  String get languageChanged => isAr
      ? 'تم تغيير اللغة. أهلاً بك في مُبصر.'
      : 'Language changed. Welcome to MUBSER.';
  String get chooseLanguage => isAr
      ? 'اختر اللغة'
      : 'Choose the language';
  String get speakingFaster =>
      isAr ? 'سأتكلم أسرع' : 'I will speak faster';
  String get speakingSlower =>
      isAr ? 'سأتكلم أبطأ' : 'I will speak slower';

  String get settingsTitle => isAr ? 'الإعدادات' : 'Settings';
  String get speechRate => isAr ? 'سرعة الكلام' : 'Speech rate';
  String get speechPitch => isAr ? 'نبرة الصوت' : 'Voice pitch';
  String get speechVolume => isAr ? 'مستوى الصوت' : 'Volume';
  String get triplePressTitle => isAr
      ? 'الفتح بثلاث ضغطات على زر الصوت'
      : 'Open with triple volume-up press';
  String get triplePressOn => isAr
      ? 'مفعّلة: اضغط زر تعلية الصوت ثلاث مرات بسرعة لفتح مُبصر'
      : 'Enabled: press volume-up three times quickly to open MUBSER';
  String get triplePressOff => isAr
      ? 'غير مفعّلة. فعّل خدمة مُبصر من إعدادات إمكانية الوصول'
      : 'Not enabled. Enable the MUBSER service in Accessibility settings';
  String get notificationAccessTitle => isAr
      ? 'قراءة رسائل واتساب'
      : 'Read WhatsApp messages';
  String get notificationAccessOn => isAr
      ? 'مفعّلة: أستطيع قراءة رسائل واتساب الواردة'
      : 'Enabled: I can read incoming WhatsApp messages';
  String get notificationAccessOff => isAr
      ? 'غير مفعّلة. فعّل وصول مُبصر للإشعارات'
      : 'Not enabled. Enable MUBSER notification access';
  String get openSettings => isAr ? 'فتح الإعدادات' : 'Open settings';

  String get appsTitle => isAr ? 'التطبيقات والإنترنت' : 'Apps and web';
  String get sayAppName => isAr
      ? 'قل اسم التطبيق أو الموقع الذي تريد فتحه'
      : 'Say the name of the app or website you want to open';

  String get didNotUnderstand => isAr
      ? 'لم أفهم، قل: مساعدة، لتعرف ما أستطيع فعله'
      : 'I did not understand, say: help, to hear what I can do';
  String get homeTitle => isAr ? 'الرئيسية' : 'Home';
  String get call => isAr ? 'اتصال' : 'Call';
  String get apps => isAr ? 'تطبيقات' : 'Apps';
  String get web => isAr ? 'إنترنت' : 'Web';
  String get settings => isAr ? 'إعدادات' : 'Settings';

  String timeIs(DateTime t) {
    final h = t.hour;
    final m = t.minute.toString().padLeft(2, '0');
    return isAr ? 'الساعة الآن $h:$m' : 'The time is $h:$m';
  }

  String dateIs(DateTime t) {
    return isAr
        ? 'اليوم ${t.day} / ${t.month} / ${t.year}'
        : 'Today is ${t.day}/${t.month}/${t.year}';
  }
}
