import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:lanshare_pin/src/models/device_model.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lanshare_pin/src/constants/keys.dart';

class NetworkClient {
  Future<String> verifyPin(String ip, int port, String pin) async {
    final url = Uri.parse('http://$ip:$port/auth/verifyPin');
    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'pin': pin}),
    );

    if (response.statusCode == 200) {
      final body = jsonDecode(response.body);
      return body['token'];
    } else {
      throw Exception('Authentication failed: ${response.statusCode} ${response.body}');
    }
  }

  Future<List<Map<String, dynamic>>> listFiles(String ip, int port, String token, String path) async {
    final url = Uri.parse('http://$ip:$port/files/list').replace(queryParameters: {'path': path});
    final response = await http.get(
      url,
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      final List<dynamic> list = jsonDecode(response.body);
      return list.cast<Map<String, dynamic>>();
    } else {
      throw Exception('Failed to list files: ${response.statusCode}');
    }
  }

  String getDownloadUrl(String ip, int port, String token, String path) {
     return Uri.parse('http://$ip:$port/files/download').replace(queryParameters: {'path': path}).toString();
  }
}
