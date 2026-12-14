import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../providers/providers.dart';
import '../providers/emergency_provider.dart';

class EmergencyChatScreen extends ConsumerStatefulWidget {
  final Map<String, dynamic> data;

  const EmergencyChatScreen({super.key, required this.data});

  @override
  ConsumerState<EmergencyChatScreen> createState() => _EmergencyChatScreenState();
}

class _EmergencyChatScreenState extends ConsumerState<EmergencyChatScreen> {
  static const double _tileSize = 256.0;
  static const int _mapZoom = 16;

  Timer? _pollingTimer;
  List<dynamic> _messages = [];
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isSending = false;
  bool _hasLoadedInitialMessages = false;

  ({double lat, double lng})? _getCoordinates() {
    final rawLat = widget.data['latitude'];
    final rawLng = widget.data['longitude'];

    if (rawLat == null || rawLng == null) return null;

    final lat = double.tryParse(rawLat.toString());
    final lng = double.tryParse(rawLng.toString());

    if (lat == null || lng == null || lat.isNaN || lng.isNaN || (lat == 0.0 && lng == 0.0)) {
      return null;
    }

    return (lat: lat, lng: lng);
  }

  String? _generateMapsUrl() {
    final coords = _getCoordinates();
    if (coords == null) {
      debugPrint('SOS_ERROR: Coordinates are null or 0,0');
      return null;
    }

    // Force decimal formatting using '.' (never locale commas)
    final latStr = coords.lat.toStringAsFixed(6).replaceAll(',', '.');
    final lngStr = coords.lng.toStringAsFixed(6).replaceAll(',', '.');

    final encodedLat = Uri.encodeComponent(latStr);
    final encodedLng = Uri.encodeComponent(lngStr);

    final url = 'https://www.google.com/maps/search/?api=1&query=$encodedLat,$encodedLng';
    debugPrint('SOS_LOG: Generating Maps URL in Chat: $url');
    return url;
  }

  Future<void> _openMaps(String url) async {
    final uri = Uri.parse(url);
    try {
      final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched) {
        await launchUrl(uri, mode: LaunchMode.platformDefault);
      }
    } catch (e) {
      debugPrint('SOS_ERROR: Could not launch $url ($e)');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open Maps application.')),
        );
      }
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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(emergencyNotifierProvider.notifier).setActiveSession(widget.data);
    });
    _fetchMessages();
    _pollingTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      _fetchMessages();
    });
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  bool _isNearBottom() {
    if (!_scrollController.hasClients) return true;
    final pos = _scrollController.position;
    return pos.maxScrollExtent - pos.pixels < 120;
  }

  Future<void> _fetchMessages({bool forceScrollToBottom = false}) async {
    final sessionId = int.tryParse((widget.data['sessionId'] ?? widget.data['id'])?.toString() ?? '');
    if (sessionId == null) return;

    try {
      final res = await ref.read(emergencyServiceProvider).getMessages(sessionId);
      if (res.data['success'] == true) {
        if (mounted) {
          final newMessages = res.data['data'] as List;
          final hasChanged = newMessages.length != _messages.length ||
              (newMessages.isNotEmpty &&
                  _messages.isNotEmpty &&
                  newMessages.last['id'] != _messages.last['id']);

          if (!_hasLoadedInitialMessages) {
            _hasLoadedInitialMessages = true;
            setState(() {
              _messages = newMessages;
            });
            if (forceScrollToBottom) {
              _scrollToBottom();
            }
          } else if (hasChanged) {
            final shouldAutoScroll = forceScrollToBottom || _isNearBottom();
            setState(() {
              _messages = newMessages;
            });
            if (shouldAutoScroll) {
              _scrollToBottom();
            }
          }
        }
      }

      // Check if session has been closed or expired on the backend
      final detailsRes = await ref.read(emergencyServiceProvider).getSessionDetails(sessionId);
      if (detailsRes.data['success'] == true) {
        final status = detailsRes.data['data']?['status']?.toString();
        if (status == 'Closed' || status == 'Expired') {
          _pollingTimer?.cancel();
          await ref.read(emergencyNotifierProvider.notifier).clearActiveSession();
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Emergency session has ended.')),
            );
            context.go('/');
          }
          return;
        }
      }
    } catch (e) {
      debugPrint('Failed to fetch messages: $e');
    }
  }

  void _scrollToBottom() {
    if (!_scrollController.hasClients) return;
    Future.delayed(const Duration(milliseconds: 100), () {
      if (!mounted || !_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _isSending) return;

    final sessionId = int.tryParse((widget.data['sessionId'] ?? widget.data['id'])?.toString() ?? '');
    if (sessionId == null) return;

    setState(() {
      _isSending = true;
    });

    try {
      final res = await ref.read(emergencyServiceProvider).sendMessage(
        sessionId,
        'Guardian',
        'Guardian',
        text,
      );

      if (res.data['success'] == true) {
        _messageController.clear();
        await _fetchMessages(forceScrollToBottom: true);
      }
    } catch (e) {
      debugPrint('Failed to send message: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isSending = false;
        });
      }
    }
  }

  String _formatTime(String? isoString) {
    if (isoString == null || isoString.isEmpty) return '';
    try {
      final date = DateTime.parse(isoString).toLocal();
      final hour = date.hour > 12 ? date.hour - 12 : (date.hour == 0 ? 12 : date.hour);
      final minute = date.minute.toString().padLeft(2, '0');
      final ampm = date.hour >= 12 ? 'PM' : 'AM';
      return '$hour:$minute $ampm';
    } catch (e) {
      return '';
    }
  }

  Widget _buildLocationMapBubble(BuildContext context) {
    final coords = _getCoordinates();
    final mapsUrl = _generateMapsUrl();
    final timestamp = _formatTime(widget.data['createdAt']?.toString() ?? widget.data['timestamp']?.toString());

    if (coords == null || mapsUrl == null) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFFEF2F2),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFFEE2E2)),
          ),
          child: const Row(
            children: [
              Icon(LucideIcons.mapPin, color: Color(0xFFEF4444), size: 18),
              SizedBox(width: 10),
              Text(
                'Emergency location unavailable',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF64748B),
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final n = math.pow(2, _mapZoom).toInt();
    final xFloat = ((coords.lng + 180.0) / 360.0) * n;
    final latRad = coords.lat * math.pi / 180.0;
    final yFloat =
        ((1.0 - math.log(math.tan(latRad) + 1.0 / math.cos(latRad)) / math.pi) / 2.0) * n;

    final tileX = xFloat.floor();
    final tileY = yFloat.floor();
    final fracX = xFloat - tileX;
    final fracY = yFloat - tileY;

    const double mapHeight = 175.0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Align(
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: 0.86,
          child: GestureDetector(
            onTap: () => _openMaps(mapsUrl),
            onLongPress: () => _copyToClipboard(mapsUrl),
            child: Container(
              height: mapHeight,
              decoration: BoxDecoration(
                color: const Color(0xFF1B1F24),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFF0F3D2E), width: 2.5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.14),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(15.5),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final cardWidth = constraints.maxWidth;
                    final gridCols = cardWidth > 460 ? 5 : 3;
                    final halfCols = gridCols ~/ 2;
                    final pinPxX = (halfCols + fracX) * _tileSize;
                    final pinPxY = (1 + fracY) * _tileSize;

                    return Stack(
                      children: [
                        // Dark street map tiles centered on exact GPS coordinate
                        Positioned(
                          left: (cardWidth / 2) - pinPxX,
                          top: (mapHeight / 2) - pinPxY,
                          width: gridCols * _tileSize,
                          height: 3 * _tileSize,
                          child: Column(
                            children: [
                              for (int dy = -1; dy <= 1; dy++)
                                Row(
                                  children: [
                                    for (int dx = -halfCols; dx <= halfCols; dx++)
                                      SizedBox(
                                        width: _tileSize,
                                        height: _tileSize,
                                        child: Stack(
                                          children: [
                                            Image.network(
                                              'https://server.arcgisonline.com/ArcGIS/rest/services/Canvas/World_Dark_Gray_Base/MapServer/tile/$_mapZoom/${tileY + dy}/${((tileX + dx) % n + n) % n}',
                                              width: _tileSize,
                                              height: _tileSize,
                                              fit: BoxFit.cover,
                                              errorBuilder: (context, error, stackTrace) => Container(
                                                width: _tileSize,
                                                height: _tileSize,
                                                color: const Color(0xFF2B2E33),
                                              ),
                                            ),
                                            Image.network(
                                              'https://server.arcgisonline.com/ArcGIS/rest/services/Canvas/World_Dark_Gray_Reference/MapServer/tile/$_mapZoom/${tileY + dy}/${((tileX + dx) % n + n) % n}',
                                              width: _tileSize,
                                              height: _tileSize,
                                              fit: BoxFit.cover,
                                              errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
                                            ),
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                            ],
                          ),
                        ),

                        // Centered red location pin matching WhatsApp location preview
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.only(bottom: 18),
                            child: Icon(
                              Icons.location_on,
                              color: Color(0xFFEF4444),
                              size: 42,
                              shadows: [
                                Shadow(
                                  color: Colors.black54,
                                  blurRadius: 10,
                                  offset: Offset(0, 3),
                                ),
                              ],
                            ),
                          ),
                        ),

                        // Bottom gradient + tap hint + timestamp
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                                colors: [Color(0xD9000000), Colors.transparent],
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Row(
                                  children: [
                                    Icon(LucideIcons.navigation, color: Colors.white, size: 12),
                                    SizedBox(width: 6),
                                    Text(
                                      'Tap to open in Maps',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                                if (timestamp.isNotEmpty)
                                  Text(
                                    timestamp,
                                    style: const TextStyle(
                                      color: Color(0xFFE2E8F0),
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FBFF),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft, color: Color(0xFF1E293B)),
          onPressed: () => context.go('/'),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Emergency Response',
              style: TextStyle(
                color: Color(0xFF1E293B),
                fontSize: 16,
                fontWeight: FontWeight.w900,
              ),
            ),
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: Colors.green,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 4),
                const Text(
                  'LIVE SESSION',
                  style: TextStyle(
                    color: Colors.green,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () async {
              final sessionId = int.tryParse((widget.data['sessionId'] ?? widget.data['id']).toString());
              final userIdStr = ref.read(persistenceServiceProvider).getUserId();
              final guardianId = userIdStr != null ? int.tryParse(userIdStr) : null;

              if (sessionId != null && guardianId != null) {
                _pollingTimer?.cancel();
                await ref.read(emergencyServiceProvider).closeSession(sessionId, guardianId);

                await ref.read(emergencyNotifierProvider.notifier).clearActiveSession();

                ref.read(notificationServiceProvider).stopSOS();

                if (context.mounted) context.go('/');
              }
            },
            child: const Text(
              'END',
              style: TextStyle(
                color: Color(0xFFE11D48),
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Session Header Info
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            color: Colors.white,
            child: const Row(
              children: [
                CircleAvatar(
                  backgroundColor: Color(0xFFF1F5F9),
                  child: Icon(LucideIcons.user, color: Color(0xFF64748B)),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Medical Responder',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                      Text(
                        'Secure encrypted channel active',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF94A3B8),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: 1 + _messages.length,
              itemBuilder: (context, index) {
                if (index == 0) {
                  return _buildLocationMapBubble(context);
                }

                final msg = _messages[index - 1];
                final isGuardian = msg['senderType'] == 'Guardian';

                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    crossAxisAlignment: isGuardian ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                    children: [
                      Container(
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.of(context).size.width * 0.8,
                        ),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isGuardian ? const Color(0xFF2563EB) : Colors.white,
                          borderRadius: BorderRadius.circular(24).copyWith(
                            bottomRight: isGuardian ? const Radius.circular(6) : const Radius.circular(24),
                            bottomLeft: isGuardian ? const Radius.circular(24) : const Radius.circular(6),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.05),
                              blurRadius: 10,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: Text(
                          msg['content'] ?? '',
                          style: TextStyle(
                            color: isGuardian ? Colors.white : const Color(0xFF1E293B),
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${msg['senderName']} • ${_formatTime(msg['createdAt']?.toString())}',
                        style: const TextStyle(
                          color: Color(0xFF94A3B8),
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),

          // Message Input
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, -5),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: TextField(
                      controller: _messageController,
                      maxLength: 500,
                      maxLines: null,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendMessage(),
                      decoration: const InputDecoration(
                        hintText: 'Type a message...',
                        hintStyle: TextStyle(color: Color(0xFF94A3B8)),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        counterText: "", // Hide counter
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                GestureDetector(
                  onTap: _sendMessage,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _isSending ? const Color(0xFF94A3B8) : const Color(0xFF1E293B),
                      shape: BoxShape.circle,
                    ),
                    child: _isSending
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Icon(LucideIcons.send, color: Colors.white, size: 20),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
