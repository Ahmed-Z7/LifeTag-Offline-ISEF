import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../core/widgets/clay_button.dart';
import '../../../core/widgets/clay_input.dart';
import '../../tags/providers/tag_provider.dart';
import '../../emergency/providers/emergency_provider.dart';
import '../../../providers/providers.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _tagCodeController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(emergencyNotifierProvider.notifier).loadActiveSession();
      ref.read(notificationServiceProvider).ensureEmergencyPermissions();
    });
  }

  @override
  void dispose() {
    _tagCodeController.dispose();
    super.dispose();
  }

  void _handleLink() async {
    final code = _tagCodeController.text.trim();
    if (code.isEmpty) return;

    final userId = ref.read(persistenceServiceProvider).getUserId();
    if (userId == null) return;

    final success = await ref.read(tagNotifierProvider.notifier).linkTag(int.parse(userId), code);
    if (success) {
      _tagCodeController.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final tagState = ref.watch(tagNotifierProvider);
    final emergencyState = ref.watch(emergencyNotifierProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FBFF),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: _buildChatButton(emergencyState),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.settings, color: Color(0xFF64748B)),
            onPressed: () => context.push('/settings'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 30),
          child: Column(
            children: [
              if (emergencyState.hasActiveChat) ...[
                const SizedBox(height: 8),
                _buildActiveChatBanner(emergencyState),
                const SizedBox(height: 12),
              ],
              Expanded(
                child: tagState.isLinked ? _buildStandbyState(tagState) : _buildLinkState(tagState),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChatButton(EmergencyState emergencyState) {
    final hasActiveChat = emergencyState.hasActiveChat;

    return Center(
      child: IconButton(
        tooltip: hasActiveChat ? 'Open Active Emergency Chat' : 'No Active Chat',
        icon: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: hasActiveChat ? const Color(0xFFFFE4E6) : Colors.transparent,
                shape: BoxShape.circle,
              ),
              child: Icon(
                LucideIcons.messageSquare,
                size: 22,
                color: hasActiveChat ? const Color(0xFFE11D48) : const Color(0xFFCBD5E1),
              ),
            ),
            if (hasActiveChat)
              Positioned(
                top: 2,
                right: 2,
                child: Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE11D48),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                ),
              ),
          ],
        ),
        onPressed: hasActiveChat
            ? () {
                context.push('/emergency-chat', extra: emergencyState.activeSession);
              }
            : null,
      ),
    );
  }

  Widget _buildActiveChatBanner(EmergencyState emergencyState) {
    return GestureDetector(
      onTap: () {
        context.push('/emergency-chat', extra: emergencyState.activeSession);
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF1F2),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFFFE4E6)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFE11D48).withOpacity(0.08),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(
                color: Color(0xFFE11D48),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                LucideIcons.messageSquare,
                size: 16,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'EMERGENCY IN PROGRESS',
                    style: TextStyle(
                      color: Color(0xFFE11D48),
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.8,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Active emergency chat is open. Tap to return.',
                    style: TextStyle(
                      color: Color(0xFF64748B),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              LucideIcons.chevronRight,
              size: 18,
              color: Color(0xFFE11D48),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLinkState(TagState tagState) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Protect a Loved One',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w900,
            color: Color(0xFF1E293B),
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Enter the Tag Code from the Life Tag bracelet to begin receiving emergency alerts.',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: Color(0xFF64748B),
            height: 1.5,
          ),
        ),
        const SizedBox(height: 40),
        
        if (tagState.error != null)
          _buildErrorBanner(tagState.error!),

        ClayInput(
          controller: _tagCodeController,
          label: 'Tag Code',
          hintText: 'Enter the bracelet code',
          prefixIcon: LucideIcons.qrCode,
        ),
        const SizedBox(height: 32),
        ClayButton(
          text: tagState.isLoading ? 'Linking...' : 'Link Tag',
          onPressed: tagState.isLoading ? null : _handleLink,
        ),
      ],
    );
  }

  Widget _buildStandbyState(TagState tagState) {
    final ownerName = tagState.linkedTag?['ownerName'] ?? 'Unknown User';
    
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Pulsing-style calm icon
        Container(
          width: 100,
          height: 100,
          decoration: BoxDecoration(
            color: const Color(0xFF0062FF).withOpacity(0.05),
            shape: BoxShape.circle,
          ),
          child: const Center(
            child: Icon(LucideIcons.shieldCheck, size: 48, color: Color(0xFF0062FF)),
          ),
        ),
        const SizedBox(height: 40),
        const Text(
          'Your Life Tag is connected',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w900,
            color: Color(0xFF1E293B),
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'We’ll notify you if an emergency alert is triggered for:',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: const Color(0xFF64748B),
            height: 1.5,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          ownerName,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: Color(0xFF0062FF),
          ),
        ),
        const SizedBox(height: 60),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.02),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(LucideIcons.rss, size: 16, color: Color(0xFF10B981)),
              SizedBox(width: 8),
              Text(
                'Passive Monitoring Active',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF10B981),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildErrorBanner(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 24),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1F2),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFFFE4E6)),
      ),
      child: Row(
        children: [
          const Icon(LucideIcons.alertTriangle, color: Color(0xFFE11D48), size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: Color(0xFFE11D48),
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
