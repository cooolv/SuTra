List<String> categories = ['النقاب', 'الخمار', 'العبايات', 'الجلباب', 'الإسدالات', 'الطرح', 'ملابس محتشمة', 'ملابس الصلاة', 'ملابس الأطفال', 'الإكسسوارات'];

String normalize(String s) => s
    .toLowerCase()
    .replaceAll(RegExp('[\u064B-\u065F\u0670\u0640]'), '')
    .replaceAll(RegExp('[أإآ]'), 'ا')
    .replaceAll('ة', 'ه')
    .replaceAll('ى', 'ي');

List<String> words(String s) => normalize(s).split(RegExp(r'\s+')).where((w) => w.length > 1).toList();

/// Prefixes of each word, so partial typing matches. "ال" is also stripped.
List<String> keywords(String text) => {
      for (final w in words(text))
        for (final v in [w, if (w.startsWith('ال')) w.substring(2)])
          for (var i = 2; i <= v.length; i++) v.substring(0, i),
    }.toList();

List<String> splitList(String s) => s.split(RegExp('[,،]')).map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
