import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:go_router/go_router.dart';
import '../../../providers/providers.dart';
import '../../../core/services/notification_service.dart';

class EmergencyAlarmScreen extends ConsumerStatefulWidget {
  final Map<String, dynamic> data;

  const EmergencyAlarmScreen({super.key, required this.data});

  @override
  ConsumerState<EmergencyAlarmScreen> createState() => _EmergencyAlarmScreenState();
}

class _EmergencyAlarmScreenState extends ConsumerState<EmergencyAlarmScreen> with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    debugPrint('SOS_LOG: EmergencyAlarmScreen initialized (Lockscreen UI)');
    
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.2).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _silenceAndUnlock() async {
    debugPrint('SOS_LOG: Silencing alarm and transitioning to Acknowledge details');
    final notificationService = ref.read(notificationServiceProvider);
    await notificationService.stopSOS();
    await notificationService.dismissKeyguard();

    if (!mounted) return;
    // Transition to Acknowledge Screen
    context.go('/emergency-acknowledge', extra: widget.data);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false, // Prevent accidental back gestures
      child: Scaffold(
        backgroundColor: const Color(0xFFE11D48),
        body: Stack(
          children: [
            // Pulsing Background Circles
            Center(
              child: AnimatedBuilder(
                animation: _pulseAnimation,
                builder: (context, child) {
                  return Container(
                    width: 300 * _pulseAnimation.value,
                    height: 300 * _pulseAnimation.value,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                  );
                },
              ),
            ),
            
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 60),
                child: Column(
                  children: [
                    const SizedBox(height: 40),
                    const Icon(LucideIcons.alertTriangle, size: 80, color: Colors.white),
                    const SizedBox(height: 24),
                    const Text(
                      'SOS ALARM',
                      style: TextStyle(
                        fontSize: 48,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        letterSpacing: -2,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'HIGH PRIORITY EMERGENCY',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Colors.white70,
                        letterSpacing: 2,
                      ),
                    ),
                    
                    const Spacer(),
                    
                    // Large Dismiss Button
                    GestureDetector(
                      onTap: _silenceAndUnlock,
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.2),
                              blurRadius: 20,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: const Center(
                          child: Text(
                            'SILENCE ALARM',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFFE11D48),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'UNLOCK DEVICE TO HELP',
                      style: TextStyle(
                        color: Colors.white70,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
