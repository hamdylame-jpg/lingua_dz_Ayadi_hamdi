import 'dart:convert';
import 'package:http/http.dart' as http;

class PlacementService {
  final String proxyUrl;
  final String appToken;

  PlacementService({required this.proxyUrl, required this.appToken});

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'X-App-Token': appToken,
      };

  Future<Map<String, dynamic>> fetchQuestions(String lang) async {
    final res = await http
        .get(Uri.parse('$proxyUrl/placement/questions?lang=$lang'), headers: _headers)
        .timeout(const Duration(seconds: 20));
    if (res.statusCode != 200) throw Exception('HTTP ${res.statusCode}');
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  Future<String> submit(String sessionId, Map<String, int> answers) async {
    final res = await http
        .post(
          Uri.parse('$proxyUrl/placement/submit'),
          headers: _headers,
          body: jsonEncode({'session_id': sessionId, 'answers': answers}),
        )
        .timeout(const Duration(seconds: 20));
    if (res.statusCode != 200) throw Exception('HTTP ${res.statusCode}');
    return jsonDecode(res.body)['level'] as String;
  }
}
