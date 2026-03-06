import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lanshare_pin/src/models/device_model.dart';
import 'package:lanshare_pin/src/providers/core_providers.dart';
import 'package:lanshare_pin/src/providers/device_list_provider.dart';
import 'package:lanshare_pin/src/providers/session_provider.dart';

class ConnectScreen extends ConsumerStatefulWidget {
  final String deviceId;
  const ConnectScreen({super.key, required this.deviceId});

  @override
  ConsumerState<ConnectScreen> createState() => _ConnectScreenState();
}

class _ConnectScreenState extends ConsumerState<ConnectScreen> {
  final _pinController = TextEditingController();
  bool _isLoading = false;
  String? _error;

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _connect(DeviceModel device) async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final client = ref.read(networkClientProvider);
      final token = await client.verifyPin(device.ip, device.port, _pinController.text);
      
      ref.read(sessionProvider.notifier).setToken(device.id, token);
      
      if (mounted) {
        context.replace('/remote?deviceId=${device.id}');
      }
    } catch (e) {
      setState(() {
        _error = 'Connection failed: ${e.toString()}';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final devices = ref.watch(deviceListProvider);
    final device = devices.firstWhere(
      (d) => d.id == widget.deviceId,
      orElse: () => DeviceModel(id: widget.deviceId, name: 'Unknown', ip: '', port: 0),
    );

    // Theme Colors
    final bgDark = const Color(0xFF0B0D12);
    final cardBg = const Color(0xFF151725);
    final accentBlue = const Color(0xFF6C63FF);

    if (device.ip.isEmpty) {
      return Scaffold(
        backgroundColor: bgDark,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: const BackButton(color: Colors.white),
          title: const Text('Device not found', style: TextStyle(color: Colors.white)),
        ),
        body: const Center(child: Text('Device is no longer available', style: TextStyle(color: Colors.grey))),
      );
    }

    return Scaffold(
      backgroundColor: bgDark,
      appBar: AppBar(
        backgroundColor: Colors.transparent, 
        elevation: 0,
        leading: const BackButton(color: Colors.white),
        centerTitle: true,
        title: Text(
          'Connect', 
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.white.withOpacity(0.05)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                   Container(
                     width: 80,
                     height: 80,
                     decoration: BoxDecoration(
                       color: accentBlue.withOpacity(0.1),
                       shape: BoxShape.circle,
                     ),
                     child: Icon(Icons.lock_outline, size: 32, color: accentBlue),
                   ),
                  const SizedBox(height: 24),
                  Text(
                    'Enter PIN',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Connecting to ${device.name}\n(${device.ip})',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.grey, height: 1.5),
                  ),
                  const SizedBox(height: 32),
                  TextField(
                    controller: _pinController,
                    keyboardType: TextInputType.number,
                    obscureText: true,
                    autofocus: true,
                    style: const TextStyle(color: Colors.white, letterSpacing: 4, fontSize: 18),
                    textAlign: TextAlign.center,
                    decoration: InputDecoration(
                      hintText: '••••',
                      hintStyle: TextStyle(color: Colors.grey[600], letterSpacing: 0),
                      filled: true,
                      fillColor: bgDark,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: accentBlue),
                      ),
                      errorText: _error,
                      contentPadding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    onSubmitted: (_) => _connect(device),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    height: 48,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : () => _connect(device),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: accentBlue,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                      ),
                      child: _isLoading 
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Text('Connect', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
