import 'package:flutter_riverpod/flutter_riverpod.dart';

class SessionNotifier extends Notifier<Map<String, String>> {
  @override
  Map<String, String> build() {
    return {};
  }

  void setToken(String deviceId, String token) {
    state = {...state, deviceId: token};
  }

  String? getToken(String deviceId) => state[deviceId];
}

final sessionProvider = NotifierProvider<SessionNotifier, Map<String, String>>(SessionNotifier.new);
