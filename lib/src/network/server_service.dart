import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:shelf_router/shelf_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lanshare_pin/src/constants/keys.dart';
import 'package:lanshare_pin/src/security/auth_manager.dart';
import 'package:path/path.dart' as p;

class LocalServerService {
  final SharedPreferences _prefs;
  final AuthManager _authManager;
  HttpServer? _server;

  LocalServerService(this._prefs, this._authManager);

  Future<void> start() async {
    final router = Router();

    router.post('/auth/verifyPin', _handleVerifyPin);
    router.get('/files/list', _handleListFiles);
    router.get('/files/download', _handleDownloadFile);

    final handler = Pipeline()
        .addMiddleware(logRequests())
        .addMiddleware(_authMiddleware)
        .addHandler(router);

    // Bind to any IPv4 port (0 lets OS choose, but we might want a range or fixed if possible, but 0 is best for avoiding conflicts)
    // Wait, discovery needs to know the port.
    // I can bind to 0, then get the port.
    _server = await shelf_io.serve(handler, InternetAddress.anyIPv4, 0); 
    
    print('Server listening on port ${_server?.port}');
    // We need to store/expose this port so DiscoveryService can advertise it.
  }

  Future<void> stop() async {
    await _server?.close();
    _server = null;
  }

  int? get port => _server?.port;

  Future<Response> _handleVerifyPin(Request request) async {
    try {
      final payload = await request.readAsString();
      final Map<String, dynamic> body = jsonDecode(payload);
      final String? pin = body['pin'];

      if (pin == null) return Response.badRequest(body: 'Missing PIN');

      final storedHash = _prefs.getString(AppKeys.pinHash);
      if (storedHash == null) return Response.internalServerError(body: 'No PIN set on server');

      final inputHash = sha256.convert(utf8.encode(pin)).toString();

      if (inputHash == storedHash) {
        final token = _authManager.generateToken();
        return Response.ok(jsonEncode({'token': token}), headers: {'content-type': 'application/json'});
      } else {
        return Response.forbidden('Invalid PIN'); 
        // In real app, avoid distinct error for pin mismatch vs user not found to prevent enumeration, 
        // but here it's specific.
      }
    } catch (e) {
      return Response.badRequest(body: 'Invalid Request');
    }
  }

  // Middleware to check authentication for /files/* routes
  Handler _authMiddleware(Handler innerHandler) {
    return (Request request) {
      // Allow auth endpoint without token
      if (request.url.path.startsWith('auth/')) {
        return innerHandler(request);
      }

      final authHeader = request.headers['Authorization'];
      if (authHeader != null && authHeader.startsWith('Bearer ')) {
        final token = authHeader.substring(7);
        if (_authManager.validateToken(token)) {
          return innerHandler(request);
        }
      }
      
      return Response.forbidden('Unauthorized');
    };
  }

  Future<Response> _handleListFiles(Request request) async {
    final sharedPath = _prefs.getString(AppKeys.sharedFolderPath);
    if (sharedPath == null) return Response.internalServerError(body: 'Shared folder not configured');

    final relPath = request.url.queryParameters['path'] ?? '/';
    
    // Security check
    final fullPath = p.normalize(p.join(sharedPath, relPath.startsWith('/') ? relPath.substring(1) : relPath));
    
    // Ensure fullPath is inside sharedPath
    if (!p.isWithin(sharedPath, fullPath) && p.equals(sharedPath, fullPath) == false) {
       return Response.forbidden('Access Denied: Path traversal detected');
    }

    final dir = Directory(fullPath);
    if (!await dir.exists()) {
      return Response.notFound('Directory not found');
    }

    try {
      final entities = await dir.list().toList();
      final List<Map<String, dynamic>> result = [];

      for (var e in entities) {
        final stat = await e.stat();
        result.add({
          'name': p.basename(e.path),
          'type': e is Directory ? 'directory' : 'file',
          'size': stat.size,
          'path': p.relative(e.path, from: sharedPath), // Return relative path for subsequent requests
        });
      }

      // Sort: Directories first, then files
      result.sort((a, b) {
        if (a['type'] == b['type']) {
          return (a['name'] as String).compareTo(b['name'] as String);
        }
        return a['type'] == 'directory' ? -1 : 1;
      });

      return Response.ok(jsonEncode(result), headers: {'content-type': 'application/json'});
    } catch (e) {
      return Response.internalServerError(body: 'Error reading directory: $e');
    }
  }

  Future<Response> _handleDownloadFile(Request request) async {
    final sharedPath = _prefs.getString(AppKeys.sharedFolderPath);
    if (sharedPath == null) return Response.internalServerError(body: 'Shared folder not configured');

    final relPath = request.url.queryParameters['path'];
    if (relPath == null) return Response.badRequest(body: 'Missing path');

    final fullPath = p.normalize(p.join(sharedPath, relPath.startsWith('/') ? relPath.substring(1) : relPath));

    if (!p.isWithin(sharedPath, fullPath)) {
       return Response.forbidden('Access Denied');
    }

    final file = File(fullPath);
    if (!await file.exists()) {
      return Response.notFound('File not found');
    }

    // Serve file
    // shelf_io doesn't automatically stream file efficiently in simple logic, 
    // but we can return body as stream.
    // For large files, we should handle ranges, but for MVP simple stream is ok.
    
    final stat = await file.stat();
    
    return Response.ok(
      file.openRead(),
      headers: {
        'Content-Type': 'application/octet-stream',
        'Content-Disposition': 'attachment; filename="${p.basename(file.path)}"',
        'Content-Length': stat.size.toString(),
      },
    );
  }
}
