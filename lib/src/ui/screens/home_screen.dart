import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lanshare_pin/src/constants/keys.dart';
import 'package:lanshare_pin/src/providers/shared_prefs_provider.dart';
import 'package:lanshare_pin/src/providers/device_list_provider.dart';
import 'package:lanshare_pin/src/providers/core_providers.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  void initState() {
    super.initState();
    // Start network services
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(networkLifecycleProvider.notifier).start();
    });
  }

  @override
  void dispose() {
    // Optionally stop services, but usually we want them running?
    // If we minimize, we might want to keep running.
    // ref.read(networkLifecycleProvider.notifier).stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final devices = ref.watch(deviceListProvider);
    final prefs = ref.watch(sharedPreferencesProvider);
    final myName = prefs.getString(AppKeys.displayName) ?? 'Me';
    final myPath = prefs.getString(AppKeys.sharedFolderPath) ?? '';
    final isServiceRunning = ref.watch(networkLifecycleProvider);

    // Color Palette from Image (Approximate)
    final bgDark = const Color(0xFF0B0D12); // Deep Background
    final cardBg = const Color(0xFF151725); // Card Background
    final accentBlue = const Color(0xFF6C63FF); 
    final textGrey = const Color(0xFF8F9BB3);

    return Scaffold(
      backgroundColor: bgDark,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Header Section
              _buildHeader(context, myName, isServiceRunning),
              
              const SizedBox(height: 32),

              // 2. Shared Content Card (Visual Match)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      const Color(0xFF1E2140),
                      const Color(0xFF151725),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white.withOpacity(0.05)),
                ),
                child: Row(
                  children: [
                    // Icon Box
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: accentBlue.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.auto_awesome, color: accentBlue, size: 24),
                    ),
                    const SizedBox(width: 16),
                    // Text Content
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Shared Content Analysis',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Sharing: $myPath\nThis folder is currently accessible to devices on your local network.',
                            style: TextStyle(
                              color: textGrey,
                              fontSize: 12,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 40),

              // 3. Discovered Devices Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Discovered Devices',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final service = ref.read(networkLifecycleProvider.notifier);
                      // Simple restart to refresh discovery
                      await service.stop();
                      await service.start();
                    },
                    icon: const Icon(Icons.refresh, size: 16),
                    label: const Text('Refresh'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: accentBlue,
                      side: BorderSide(color: accentBlue.withOpacity(0.5)),
                      backgroundColor: accentBlue.withOpacity(0.05),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 16),

              // 4. Devices Grid (Responsive)
              if (devices.isEmpty)
                 Container(
                   width: double.infinity,
                   padding: const EdgeInsets.all(40),
                   alignment: Alignment.center,
                   decoration: BoxDecoration(
                     color: cardBg.withOpacity(0.5),
                     borderRadius: BorderRadius.circular(16),
                     border: Border.all(color: Colors.white.withOpacity(0.02)),
                   ),
                   child: Column(
                     children: [
                       Icon(Icons.radar, size: 48, color: textGrey.withOpacity(0.3)),
                       const SizedBox(height: 16),
                       Text(
                         'Scaning local network for peers...',
                         style: TextStyle(color: textGrey),
                       ),
                     ],
                   ),
                 )
              else
                LayoutBuilder(
                  builder: (context, constraints) {
                    // Responsive Grid Calculation
                    // Min card width ~ 280-300px
                    final double gridWidth = constraints.maxWidth;
                    final int crossAxisCount = (gridWidth / 300).floor().clamp(1, 4);
                    // Aspect ratio for cards (Width / Height)
                    // Card height approx 80px, width flexible.
                    // ratio = width / 80.
                    
                    return GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                        mainAxisExtent: 90, // Fixed height for device cards
                      ),
                      itemCount: devices.length,
                      itemBuilder: (context, index) {
                         final device = devices[index];
                         return _buildDeviceCard(context, device, cardBg, accentBlue);
                      },
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, String myName, bool isServiceRunning) {
    return Row(
      children: [
        // Logo & Title
        Icon(Icons.wifi_tethering, color: const Color(0xFF10B981), size: 28), // Green wifi icon
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'LanShare PIN',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            Text(
              isServiceRunning ? 'Network Discovery Active' : 'Service Stopped',
              style: TextStyle(
                color: isServiceRunning ? const Color(0xFF64748B) : Colors.redAccent,
                fontSize: 12,
              ),
            ),
          ],
        ),
        
        const Spacer(),

        // // Exit Button
        // TextButton.icon(
        //   onPressed: () => context.push('/settings'), // Go to settings for full reset/exit or we can implement quick exit here
        //   icon: const Icon(Icons.logout, size: 16, color: Color(0xFFFF5252)),
        //   label: const Text('Exit', style: TextStyle(color: Color(0xFFFF5252))),
        //   style: TextButton.styleFrom(
        //     padding: const EdgeInsets.symmetric(horizontal: 16),
        //   ),
        // ),

        // User Chip
        InkWell(
          onTap: () => context.push('/settings'),
          child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFF1F2937),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withOpacity(0.1)),
          ),
          child: Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: Color(0xFF10B981), // Green dot
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$myName (Me)',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w500,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
    ),
      ],
    );
  }

  Widget _buildDeviceCard(BuildContext context, device, Color bg, Color accent) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          context.push('/connect/${device.id}?name=${Uri.encodeComponent(device.name)}&ip=${device.ip}&port=${device.port}');
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withOpacity(0.05)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              // Icon
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.phone_iphone, // Dynamic based on device type later?
                  color: Colors.white70, 
                  size: 20
                ),
              ),
              const SizedBox(width: 16),
              // Info
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      device.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      device.ip,
                      style: const TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              // Check
              const Icon(Icons.verified_user_outlined, color: Color(0xFF10B981), size: 18),
            ],
          ),
        ),
      ),
    );
  }
}

// Simple Widget for Spinner to avoid package import if not present
class SpinKitPulse extends StatefulWidget {
  final Color color;
  final double size;
  const SpinKitPulse({super.key, required this.color, required this.size});

  @override
  State<SpinKitPulse> createState() => _SpinKitPulseState();
}

class _SpinKitPulseState extends State<SpinKitPulse> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(seconds: 1))..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: Tween(begin: 0.5, end: 1.0).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut)),
      child: FadeTransition(
        opacity: Tween(begin: 0.5, end: 1.0).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut)),
        child: Icon(Icons.circle, color: widget.color, size: widget.size),
      ),
    );
  }
}
