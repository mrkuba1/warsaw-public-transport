import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:warsaw_public_transport/data/secrets.dart';

class ApiException implements Exception {
  final String message;
  ApiException(this.message);

  @override
  String toString() => message;
}

abstract class BABaseClient {
  Future<http.Response> post(Uri uri, Map<String, String> body) {
    return http
        .post(
          uri,
          headers: {
            'Authorization': Secrets.token,
            'Content-Type': 'application/json',
          },
          body: json.encode(body),
        )
        .timeout(const Duration(seconds: 20));
  }

  List<dynamic> getResultList(http.Response response) {
    if (response.statusCode == 500) {
      // nowe API daje 500 na wszystko: zly token, zly przystanek, zla linia
      throw ApiException('API odrzuciło zapytanie (500) - sprawdź token');
    }
    if (response.statusCode != 200) {
      throw ApiException('Błąd API: ${response.statusCode}');
    }

    final text = utf8.decode(response.bodyBytes).trim();
    if (text.isEmpty || text == 'null') {
      return [];
    }

    final decoded = json.decode(text);
    if (decoded is List) {
      return decoded;
    }
    if (decoded is Map && decoded['result'] is List) {
      return decoded['result'];
    }
    if (decoded is Map && decoded['result'] == null) {
      return [];
    }
    throw ApiException('Dziwna odpowiedź z API: $text');
  }
}
