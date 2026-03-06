import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nsd/nsd.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lanshare_pin/src/constants/keys.dart';
import 'package:lanshare_pin/src/models/device_model.dart';
import 'package:lanshare_pin/src/providers/device_list_provider.dart';

class DiscoveryService {
  final SharedPreferences _prefs;
  final DeviceListNotifier _deviceListNotifier;
  
  Registration? _registration;
  Discovery? _discovery;
  static const String _serviceType = '_lanshare._tcp';

  DiscoveryService(this._prefs, this._deviceListNotifier);

  Future<void> start(int port) async {
    final deviceId = _prefs.getString(AppKeys.deviceId);
    final displayName = _prefs.getString(AppKeys.displayName) ?? 'Unknown';

    if (deviceId == null) return;

    // Register Service
    try {
      _registration = await register(
        Service(
          name: deviceId, // Use ID as service name to be unique
          type: _serviceType,
          port: port,
          txt: {
            'id': utf8.encode(deviceId),
            'name': utf8.encode(displayName),
          },
        ),
      );
      debugPrint('Service registered: ${_registration?.service.name}');
    } catch (e) {
      debugPrint('Error registering service: $e');
    }

    // Start Discovery
    try {
      _discovery = await startDiscovery(_serviceType, autoResolve: true);
      _discovery!.addServiceListener((service, status) {
        if (status == ServiceStatus.found) {
          _handleServiceFound(service);
        } else {
          // Handle lost?
          // For now, we don't strictly remove, or we can logic check.
        }
      });
      debugPrint('Discovery started');
    } catch (e) {
       debugPrint('Error starting discovery: $e');
    }
  }

  void _handleServiceFound(Service service) {
    // Check if it's us (using ID)
    final myId = _prefs.getString(AppKeys.deviceId);
    final remoteIdBytes = service.txt?['id'];
    
    // Safety: nsd txt values are Uint8List?
    if (remoteIdBytes == null) return;
    
    final remoteId = utf8.decode(remoteIdBytes);

    if (remoteId == myId) return;

    final nameBytes = service.txt?['name'];
    final name = nameBytes != null ? utf8.decode(nameBytes) : (service.name ?? 'Unknown');

    final host = service.host;
    final port = service.port;
    
    if (host != null && port != null) {
      _deviceListNotifier.addOrUpdateDevice(DeviceModel(
        id: remoteId,
        name: name ?? 'Unknown',
        ip: host,
        port: port,
      ));
    }
  }

  Future<void> stop() async {
    if (_registration != null) {
      await unregister(_registration!);
      _registration = null;
    }
    if (_discovery != null) {
      await stopDiscovery(_discovery!);
      _discovery = null;
    }
  }
}
