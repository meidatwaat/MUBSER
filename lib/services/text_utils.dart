/// أدوات نصية مشتركة: تطبيع العربية للمطابقة التقريبية للأسماء والأوامر.
///
/// Normalize Arabic text for fuzzy matching of names and commands:
/// - remove diacritics (tashkeel)
/// - unify alef forms (أإآ → ا)، teh marbuta (ة → ه)، yeh (ى → ي)
/// - collapse whitespace, lowercase latin
String normalizeArabic(String input) {
  var s = input.trim().toLowerCase();
  // إزالة التشكيل
  s = s.replaceAll(RegExp(r'[\u064B-\u0652\u0670]'), '');
  // توحيد الألف
  s = s.replaceAll(RegExp(r'[أإآٱ]'), 'ا');
  // التاء المربوطة -> هاء، والألف المقصورة -> ياء
  s = s.replaceAll('ة', 'ه');
  s = s.replaceAll('ى', 'ي');
  // إزالة الهمزة على السطر والواو
  s = s.replaceAll('ؤ', 'و');
  s = s.replaceAll('ئ', 'ي');
  // مسافات زائدة
  s = s.replaceAll(RegExp(r'\s+'), ' ');
  return s.trim();
}

/// هل [query] يطابق [name]؟ مطابقة بالاحتواء بعد التطبيع، أو تطابق كل الكلمات.
bool nameMatches(String query, String name) {
  final q = normalizeArabic(query);
  final n = normalizeArabic(name);
  if (q.isEmpty || n.isEmpty) return false;
  if (n.contains(q) || q.contains(n)) return true;
  // كل كلمات البحث موجودة في الاسم (بأي ترتيب)
  final qWords = q.split(' ').where((w) => w.length > 1).toList();
  if (qWords.isEmpty) return false;
  return qWords.every((w) => n.contains(w));
}

/// اختيار أفضل لغة تعرف على الكلام (STT) متاحة على الجهاز.
/// [wanted] مثل 'ar_EG'، و[installed] رموز اللغات المثبتة، و[systemLocaleId]
/// لغة النظام. يرجع null إن لم تكن هناك لغات مثبتة إطلاقاً (فيستخدم
/// المعرّف لغته الافتراضية). الترتيب: المطلوبة تماماً، ثم أي لغة بنفس
/// البادئة (أي ar_* للعربية)، ثم لغة النظام، ثم أول لغة مثبتة.
String? pickSttLocaleId(
  String wanted,
  List<String> installed,
  String? systemLocaleId,
) {
  if (installed.contains(wanted)) return wanted;
  String prefix(String id) => id.split('_').first.split('-').first;
  final wantPrefix = prefix(wanted);
  for (final id in installed) {
    if (prefix(id) == wantPrefix) return id;
  }
  if (systemLocaleId != null) {
    if (installed.contains(systemLocaleId)) return systemLocaleId;
    final sysPrefix = prefix(systemLocaleId);
    for (final id in installed) {
      if (prefix(id) == sysPrefix) return id;
    }
  }
  if (installed.isNotEmpty) return installed.first;
  return null;
}

/// مسافة ليفنشتاين بسيطة للمطابقة التقريبية (للأسماء القصيرة).
int levenshtein(String a, String b) {
  if (a == b) return 0;
  if (a.isEmpty) return b.length;
  if (b.isEmpty) return a.length;
  final prev = List<int>.generate(b.length + 1, (i) => i);
  final curr = List<int>.filled(b.length + 1, 0);
  for (var i = 1; i <= a.length; i++) {
    curr[0] = i;
    for (var j = 1; j <= b.length; j++) {
      final cost = a[i - 1] == b[j - 1] ? 0 : 1;
      curr[j] = [
        curr[j - 1] + 1,
        prev[j] + 1,
        prev[j - 1] + cost,
      ].reduce((x, y) => x < y ? x : y);
    }
    for (var j = 0; j <= b.length; j++) {
      prev[j] = curr[j];
    }
  }
  return prev[b.length];
}
