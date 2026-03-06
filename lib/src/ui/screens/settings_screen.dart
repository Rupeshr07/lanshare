import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lanshare_pin/src/constants/keys.dart';
import 'package:lanshare_pin/src/providers/shared_prefs_provider.dart';
import 'package:lanshare_pin/src/providers/core_providers.dart';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:crypto/crypto.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _nameController = TextEditingController();
  
  @override
  void initState() {
    super.initState();
    final prefs = ref.read(sharedPreferencesProvider);
    _nameController.text = prefs.getString(AppKeys.displayName) ?? '';
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _updateName() async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString(AppKeys.displayName, _nameController.text);
    // Restart service to broadcast new name
    _restartService();
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Name updated')));
  }

  Future<void> _updateFolder() async {
    final result = await FilePicker.platform.getDirectoryPath();
    if (result != null) {
      final prefs = ref.read(sharedPreferencesProvider);
      await prefs.setString(AppKeys.sharedFolderPath, result);
      if (mounted) {
        setState(() {}); // Rebuild to show new path
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Shared folder updated')));
      }
    }
  }

  Future<void> _updatePin() async {
    final controller = TextEditingController();
    final newPin = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New PIN'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          obscureText: true,
          maxLength: 8,
          decoration: const InputDecoration(labelText: 'Enter new PIN'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (newPin != null && newPin.length >= 4) {
      final prefs = ref.read(sharedPreferencesProvider);
      final hash = sha256.convert(utf8.encode(newPin)).toString();
      await prefs.setString(AppKeys.pinHash, hash);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('PIN updated')));
    }
  }

  Future<void> _restartService() async {
    // If running, restart to apply changes (name, port, etc)
    final service = ref.read(networkLifecycleProvider.notifier);
    final isRunning = ref.read(networkLifecycleProvider);
    if (isRunning) {
      await service.stop();
      await service.start();
    }
  }

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(sharedPreferencesProvider);
    final isRunning = ref.watch(networkLifecycleProvider);
    final folder = prefs.getString(AppKeys.sharedFolderPath);

    // Theme Colors
    final bgDark = const Color(0xFF0B0D12);
    final cardBg = const Color(0xFF151725);
    final accentBlue = const Color(0xFF6C63FF);
    final textGrey = const Color(0xFF8F9BB3);

    return Scaffold(
      backgroundColor: bgDark,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Settings', 
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)
        ),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          // Visibility Card
          _buildSettingCard(
            title: 'Visible on Network',
            subtitle: isRunning ? 'Sharing enabled' : 'Not visible',
            trailing: Switch(
              value: isRunning,
              activeColor: accentBlue,
              onChanged: (val) {
                final service = ref.read(networkLifecycleProvider.notifier);
                if (val) service.start(); else service.stop();
              },
            ),
            icon: Icons.wifi_tethering,
            iconColor: isRunning ? const Color(0xFF10B981) : textGrey,
          ),

          const SizedBox(height: 16),

          // Name Card
          _buildSettingCard(
            title: 'Display Name',
            subtitle: _nameController.text,
            actionIcon: Icons.edit,
            onTap: () {
               showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  backgroundColor: cardBg,
                  title: const Text('Edit Name', style: TextStyle(color: Colors.white)),
                  content: TextField(
                    controller: _nameController,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: bgDark,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                    TextButton(
                      onPressed: () { _updateName(); Navigator.pop(context); },
                      child: const Text('Save'),
                    ),
                  ],
                ),
              );
            },
            icon: Icons.person_outline,
          ),

          const SizedBox(height: 16),

          // Folder Card
          _buildSettingCard(
            title: 'Shared Folder',
            subtitle: folder ?? 'None',
            actionIcon: Icons.folder_open,
            onTap: _updateFolder,
            icon: Icons.folder_outlined,
          ),

          const SizedBox(height: 16),

          // PIN Card
          _buildSettingCard(
            title: 'Security PIN',
            subtitle: 'Tap to change',
            actionIcon: Icons.lock_outline,
            onTap: _updatePin,
            icon: Icons.shield_outlined,
          ),

          const SizedBox(height: 16),

          // Device ID Info (Read only)
          _buildSettingCard(
            title: 'Device ID',
            subtitle: prefs.getString(AppKeys.deviceId) ?? 'Unknown',
            icon: Icons.fingerprint,
            isReadOnly: true,
          ),

          const SizedBox(height: 48),

          // Reset & Exit Button
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: () {
                 showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    backgroundColor: cardBg,
                    title: const Text('Reset App?', style: TextStyle(color: Colors.white)),
                    content: const Text(
                      'This will clear all data and close the app. You will need to setup again.',
                      style: TextStyle(color: Colors.grey),
                    ),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                      TextButton(
                        style: TextButton.styleFrom(foregroundColor: Colors.red),
                        onPressed: () async {
                          await ref.read(networkLifecycleProvider.notifier).stop();
                          final prefs = ref.read(sharedPreferencesProvider);
                          await prefs.clear();
                          if (mounted) await SystemChannels.platform.invokeMethod('SystemNavigator.pop');
                          exit(0);
                        },
                        child: const Text('Reset & Exit'),
                      ),
                    ],
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2C1517), // Dark red bg
                foregroundColor: const Color(0xFFFF5252), // Red text
                side: const BorderSide(color: Color(0xFFFF5252), width: 1.5),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 0,
              ),
              child: const Text(
                'Reset & Exit',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingCard({
    required String title,
    required String subtitle,
    IconData? icon,
    Color? iconColor,
    IconData? actionIcon,
    Widget? trailing,
    VoidCallback? onTap,
    bool isReadOnly = false,
  }) {
    // Card Style
    final cardBg = const Color(0xFF151725);
    final textGrey = const Color(0xFF8F9BB3);
    final primary = const Color(0xFF6C63FF).withOpacity(0.5);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withOpacity(0.05)),
        ),
        child: Row(
          children: [
            // Leading Icon
            if (icon != null) ...[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: (iconColor ?? Colors.white).withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: iconColor ?? Colors.white, size: 20),
              ),
              const SizedBox(width: 16),
            ],
            
            // Text
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: textGrey,
                      fontSize: 13,
                      fontFamily: isReadOnly ? 'monospace' : null,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),

            // Trailing Action
            if (trailing != null)
              trailing
            else if (actionIcon != null)
              Icon(actionIcon, color: textGrey, size: 20)
            else if (!isReadOnly)
              Icon(Icons.chevron_right, color: textGrey, size: 20),
          ],
        ),
      ),
    );
  }
}
