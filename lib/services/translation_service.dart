import 'dart:convert';
import 'package:http/http.dart' as http;

class TranslationService {
  static const String _apiKey = 'AIzaSyA0PAIWb7wuY5vBNJ0P6eExJYXypvil2Ig';
  static final Map<String, String> _cache = {};

  // Tek metin çevir
  static Future<String> translate(String text, String targetLang) async {
    if (targetLang == 'tr' || text.isEmpty) return text;

    final cacheKey = '${text}_$targetLang';
    if (_cache.containsKey(cacheKey)) return _cache[cacheKey]!;

    try {
      final url = Uri.parse(
        'https://translation.googleapis.com/language/translate/v2'
        '?key=$_apiKey'
        '&q=${Uri.encodeComponent(text)}'
        '&source=tr'
        '&target=$targetLang'
        '&format=text',
      );
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final translated = data['data']['translations'][0]['translatedText'] as String;
        _cache[cacheKey] = translated;
        return translated;
      }
    } catch (e) {
      return text;
    }
    return text;
  }

  // Birden fazla metni aynı anda çevir (daha verimli)
  static Future<List<String>> translateBatch(List<String> texts, String targetLang) async {
    if (targetLang == 'tr') return texts;

    final results = List<String>.filled(texts.length, '');
    final toTranslate = <int, String>{};

    for (int i = 0; i < texts.length; i++) {
      if (texts[i].isEmpty) {
        results[i] = texts[i];
        continue;
      }
      final cacheKey = '${texts[i]}_$targetLang';
      if (_cache.containsKey(cacheKey)) {
        results[i] = _cache[cacheKey]!;
      } else {
        toTranslate[i] = texts[i];
      }
    }

    if (toTranslate.isEmpty) return results;

    try {
      final queryParams = toTranslate.values
          .map((t) => 'q=${Uri.encodeComponent(t)}')
          .join('&');

      final url = Uri.parse(
        'https://translation.googleapis.com/language/translate/v2'
        '?key=$_apiKey'
        '&$queryParams'
        '&source=tr'
        '&target=$targetLang'
        '&format=text',
      );

      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final translations = data['data']['translations'] as List;
        int idx = 0;
        for (final key in toTranslate.keys) {
          final translated = translations[idx]['translatedText'] as String;
          _cache['${toTranslate[key]}_$targetLang'] = translated;
          results[key] = translated;
          idx++;
        }
      } else {
        for (final key in toTranslate.keys) {
          results[key] = toTranslate[key]!;
        }
      }
    } catch (e) {
      for (final key in toTranslate.keys) {
        results[key] = toTranslate[key]!;
      }
    }

    return results;
  }

  // Dil kodunu Google Translate koduna çevir
  static String getGoogleLangCode(String localeCode) {
    switch (localeCode) {
      case 'tr': return 'tr';
      case 'en': return 'en';
      case 'ko': return 'ko';
      case 'zh': return 'zh';
      case 'ja': return 'ja';
      case 'es': return 'es';
      default: return 'en';
    }
  }
}