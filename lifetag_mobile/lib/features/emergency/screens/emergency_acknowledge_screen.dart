import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/widgets/clay_button.dart';
import '../../tags/providers/tag_provider.dart';
import '../../../providers/providers.dart';
import '../../../core/services/notification_service.dart';
import '../providers/emergency_provider.dart';

class EmergencyAcknowledgeScreen extends ConsumerStatefulWidget {
  final Map<String, dynamic> data;

  const EmergencyAcknowledgeScreen({super.key, required this.data});

  @override
  ConsumerState<EmergencyAcknowledgeScreen> createState() => _EmergencyAcknowledgeScreenState();
}

class _EmergencyAcknowledgeScreenState extends ConsumerState<EmergencyAcknowledgeScreen> {
  bool _isAcknowledging = false;

  String? _generateMapsUrl() {
    final rawLat = widget.data['latitude'];
    final rawLng = widget.data['longitude'];
    
    if (rawLat == null || rawLng == null) {
      debugPrint('SOS_ERROR: Coordinates are null');
      return null;
    }
    
    final lat = double.tryParse(rawLat.toString());
    final lng = double.tryParse(rawLng.toString());
    
    if (lat == null || lng == null || lat.isNaN || lng.isNaN || (lat == 0.0 && lng == 0.0)) {
      debugPrint('SOS_ERROR: Coordinates are invalid or 0,0');
      return null;
    }

    // Force decimal formatting using '.' (never locale commas)
    final latStr = lat.toStringAsFixed(6).replaceAll(',', '.');
    final lngStr = lng.toStringAsFixed(6).replaceAll(',', '.');
    
    final encodedLat = Uri.encodeComponent(latStr);
    final encodedLng = Uri.encodeComponent(lngStr);
    
    final url = 'https://www.google.com/maps/search/?api=1&query=$encodedLat,$encodedLng';
    debugPrint('SOS_LOG: Generating Maps URL: $url');
    return url;
  }

  void _openMaps(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      debugPrint('SOS_LOG: Launching Maps in browser/external app');
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      debugPrint('SOS_ERROR: Could not launch $url');
    }
  }

  void _copyToClipboard(String url) {
    Clipboard.setData(ClipboardData(text: url));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Maps URL copied to clipboard'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  void _handleAcknowledge() async {
    if (_isAcknowledging) return;

    final rawSessionId = widget.data['sessionId'];
    final sessionId = rawSessionId is int ? rawSessionId : int.tryParse(rawSessionId.toString());
    
    final userIdStr = ref.read(persistenceServiceProvider).getUserId();
    final userId = userIdStr != null ? int.tryParse(userIdStr) : null;
    
    debugPrint('SOS_LOG: Acknowledging SessionId=$sessionId, UserId=$userId');

    if (sessionId == null || userId == null) return;

    setState(() => _isAcknowledging = true);

    try {
      final response = await ref.read(emergencyServiceProvider).acknowledgeSession(sessionId, userId);
      
      if (response.data['success'] == true) {
        debugPrint('SOS_LOG: Acknowledge SUCCESS');
        await ref.read(emergencyNotifierProvider.notifier).setActiveSession(widget.data);
        if (mounted) {
          context.go('/emergency-chat', extra: widget.data);
        }
      } else {
        debugPrint('SOS_ERROR: Acknowledge FAILED - ${response.data['message']}');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: ${response.data['message']}')),
          );
        }
      }
    } catch (e) {
      debugPrint('SOS_ERROR: Acknowledge CRITICAL - $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Connection error.')),
        );
      }
    } finally {
      if (mounted) setState(() => _isAcknowledging = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tagState = ref.watch(tagNotifierProvider);
    final ownerName = tagState.linkedTag?['ownerName'] ?? 'Unknown User';
    final mapsUrl = _generateMapsUrl();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FBFF),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(LucideIcons.x, color: Color(0xFF64748B)),
          onPressed: () async {
            await ref.read(notificationServiceProvider).stopSOS();
            if (context.mounted) context.go('/');
          },
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 20),
              
              // Alarm Pulse Header
              Center(
                child: Container(
                  width: 140,
                  height: 140,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFE4E6),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFE11D48).withOpacity(0.2),
                        blurRadius: 30,
                        spreadRadius: 10,
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Icon(
                      LucideIcons.shieldAlert,
                      size: 64,
                      color: Color(0xFFE11D48),
                    ),
                  ),
                ),
              ),
              
              const SizedBox(height: 32),
              
              const Text(
                'EMERGENCY TRIGGERED',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF64748B),
                  letterSpacing: 1.5,
                ),
              ),
              
              const SizedBox(height: 8),
              
              Text(
                ownerName,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFFE11D48),
                ),
              ),
              
              const Spacer(),
              
              // Action Buttons
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(32),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    ClayButton(
                      text: _isAcknowledging ? 'Connecting...' : 'Acknowledge & Help',
                      onPressed: _isAcknowledging ? null : _handleAcknowledge,
                    ),
                    const SizedBox(height: 16),
                    if (mapsUrl != null) ...[
                      const Text(
                        'TAP TO OPEN • LONG PRESS TO COPY',
                        style: TextStyle(
                          color: Color(0xFF94A3B8),
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      GestureDetector(
                        onTap: () => _openMaps(mapsUrl),
                        onLongPress: () => _copyToClipboard(mapsUrl),
                        child: Text(
                          mapsUrl,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Color(0xFF2563EB),
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ] else ...[
                      const Text(
                        'Location unavailable',
                        style: TextStyle(
                          color: Color(0xFF94A3B8),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ]
                  ],
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}
