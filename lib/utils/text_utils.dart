const Map<String, String> polishChars = {
  'ą': 'a',
  'ć': 'c',
  'ę': 'e',
  'ł': 'l',
  'ń': 'n',
  'ó': 'o',
  'ś': 's',
  'ź': 'z',
  'ż': 'z',
};

String normalizeText(String text) {
  String result = text.toLowerCase().trim();
  polishChars.forEach((polish, latin) {
    result = result.replaceAll(polish, latin);
  });
  return result.replaceAll(RegExp(r'\s+'), ' ');
}
