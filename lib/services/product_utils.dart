// FUNCȚII AJUTĂTOARE PENTRU PRODUSE (STOC, PREȚ, CATEGORII)

/// Transformă orice valoare venită din Firestore (int, double sau text)
/// într-un număr întreg. Valorile lipsă sau invalide devin 0.
int parseInt(dynamic raw) {
  if (raw is num) return raw.toInt();
  final text = (raw ?? '').toString().trim().replaceAll(',', '.');
  return int.tryParse(text) ?? double.tryParse(text)?.toInt() ?? 0;
}

/// Transformă orice valoare venită din Firestore într-un număr zecimal.
double parseDouble(dynamic raw) {
  if (raw is num) return raw.toDouble();
  final text = (raw ?? '').toString().trim().replaceAll(',', '.');
  return double.tryParse(text) ?? 0.0;
}

// Diacritice românești (cu virgulă și cu sedilă) -> litere simple.
const Map<String, String> _diacritics = {
  'ă': 'a', // ă
  'â': 'a', // â
  'î': 'i', // î
  'ș': 's', // ș
  'ş': 's', // ş
  'ț': 't', // ț
  'ţ': 't', // ţ
};

final RegExp _alphaNumeric = RegExp(r'[a-z0-9]');

/// Text cu litere mici, fără diacritice, spații sau semne de punctuație.
/// Ex.: "Căști și audio" -> "castisiaudio", "Smartwatch-uri" -> "smartwatchuri".
String normalizeText(String input) {
  final buffer = StringBuffer();
  for (final rune in input.toLowerCase().runes) {
    final char = String.fromCharCode(rune);
    final replaced = _diacritics[char] ?? char;
    if (_alphaNumeric.hasMatch(replaced)) buffer.write(replaced);
  }
  return buffer.toString();
}

/// Verifică dacă un produs face parte din categoria aleasă.
/// Este tolerantă la diferențe de scriere între categoria din pagina
/// "Categorii" și cea salvată în Firestore (majuscule, diacritice,
/// singular/plural: "Smartwatch" ~ "Smartwatch-uri").
bool categoryMatches(dynamic productCategory, String selected) {
  final cat = normalizeText((productCategory ?? '').toString());
  final sel = normalizeText(selected);

  if (cat.isEmpty || sel.isEmpty) return false;
  if (cat == sel) return true;

  // Categoria produsului este o formă mai scurtă a celei alese
  // (ex.: "Smartwatch" în "Smartwatch-uri", "Casti" în "Casti si audio").
  if (cat.length >= 4 && sel.contains(cat)) return true;

  // Același început de cuvânt (ex.: "Telefon" ~ "Telefoane").
  const int prefixLength = 6;
  if (cat.length >= prefixLength &&
      sel.length >= prefixLength &&
      cat.substring(0, prefixLength) == sel.substring(0, prefixLength)) {
    return true;
  }

  // Denumiri alternative des folosite.
  if (sel.startsWith('smartwatch')) {
    return cat.contains('watch') || cat.contains('ceas');
  }
  if (sel.startsWith('casti')) {
    return cat.contains('audio') || cat.contains('headphone');
  }

  return false;
}
