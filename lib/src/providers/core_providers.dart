import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lanshare_pin/src/security/auth_manager.dart';
import 'package:lanshare_pin/src/network/server_service.dart';
import 'package:lanshare_pin/src/network/discovery_service.dart';
import 'package:lanshare_pin/src/providers/shared_prefs_provider.dart';
import 'package:lanshare_pin/src/providers/device_list_provider.dart';
import 'package:lanshare_pin/src/network/network_client.dart';

final authManagerProvider = Provider<AuthManager>((ref) {
  return AuthManager();
});

final localServerProvider = Provider<LocalServerService>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  final authManager = ref.watch(authManagerProvider);
  return LocalServerService(prefs, authManager);
});

final discoveryServiceProvider = Provider<DiscoveryService>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  final deviceListNotifier = ref.read(deviceListProvider.notifier);
  return DiscoveryService(prefs, deviceListNotifier);
});

// A notifier to manage the lifecycle of network services
class NetworkLifecycleNotifier extends Notifier<bool> {
  // We can't pass args to constructor easily in Notifier, 
  // so we retrieve them via ref in methods or build.
  // Actually, we can use ref.watch/read inside methods/build.
  
  late final LocalServerService _server;
  late final DiscoveryService _discovery;

  @override
  bool build() {
    _server = ref.watch(localServerProvider);
    _discovery = ref.watch(discoveryServiceProvider);
    return false;
  }

  Future<void> start() async {
    if (state) return;
    await _server.start();
    final port = _server.port;
    if (port != null) {
      await _discovery.start(port);
      state = true;
    }
  }

  Future<void> stop() async {
    if (!state) return;
    await _discovery.stop();
    await _server.stop();
    state = false;
  }
}

final networkLifecycleProvider = NotifierProvider<NetworkLifecycleNotifier, bool>(NetworkLifecycleNotifier.new);

final networkClientProvider = Provider((ref) => NetworkClient());
