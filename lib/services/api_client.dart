import 'dart:convert';
import 'package:http/http.dart' as http;

/// Change this to your backend URL.
/// - Android emulator (recommended): http://10.0.2.2:8000
/// - Physical device: use your PC machine IP, e.g. http://192.168.x.x:8000
const String BASE_URL = 'http://192.168.0.210:8000';

class ApiClient {
  final http.Client _http;
  ApiClient({http.Client? httpClient}) : _http = httpClient ?? http.Client();

  Future<Map<String, dynamic>> getJson(
    String path, {
    String? token,
    Map<String, String>? query,
  }) async {
    final uri = Uri.parse('$BASE_URL$path').replace(queryParameters: query);
    final res = await _http.get(uri, headers: _headers(token: token));
    return _decode(res);
  }

  Future<Map<String, dynamic>> postJson(
    String path, {
    String? token,
    Map<String, dynamic>? body,
  }) async {
    final uri = Uri.parse('$BASE_URL$path');
    final res = await _http.post(
      uri,
      headers: {
        ..._headers(token: token),
        'Content-Type': 'application/json',
      },
      body: jsonEncode(body ?? const {}),
    );
    return _decode(res);
  }

  Map<String, String> _headers({String? token}) => {
        if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
      };

  Map<String, dynamic> _decode(http.Response res) {
    final data = jsonDecode(res.body.isEmpty ? '{}' : res.body) as Map<String, dynamic>;
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return data;
    }
    throw Exception(data['error']?.toString() ?? 'Request failed (${res.statusCode})');
  }
  Future<void> startEmergency() async {
  final response = await http.post(
    Uri.parse('$BASE_URL/api/emergencies/start'),
    headers: {'Content-Type': 'application/json'},
    body: jsonEncode({
      "location": "Chennai",
    }),
  );

  print(response.body);
}
}

