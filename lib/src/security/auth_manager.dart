import 'dart:math';

class AuthManager {
  final Map<String, DateTime> _tokens = {}; // Token -> Expiry
  static const Duration _tokenValidity = Duration(minutes: 30);

  String generateToken() {
    final random = Random.secure();
    final values = List<int>.generate(32, (i) => random.nextInt(256));
    final token = values.map((e) => e.toRadixString(16).padLeft(2, '0')).join();
    
    _tokens[token] = DateTime.now().add(_tokenValidity);
    return token;
  }

  bool validateToken(String token) {
    _cleanupTokens();
    
    if (!_tokens.containsKey(token)) return false;
    
    if (DateTime.now().isAfter(_tokens[token]!)) {
      _tokens.remove(token);
      return false;
    }
    
    // Refresh token on use? Or fixed expiry? Fixed is safer for short lived.
    return true;
  }

  void _cleanupTokens() {
    _tokens.removeWhere((_, expiry) => DateTime.now().isAfter(expiry));
  }
}
