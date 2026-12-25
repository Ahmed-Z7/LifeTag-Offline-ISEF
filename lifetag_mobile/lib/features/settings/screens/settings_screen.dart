import 'package:flutter/material.dart';
import '../../../core/widgets/server_settings_dialog.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../auth/providers/auth_provider.dart';
import '../../tags/providers/tag_provider.dart';
import '../../../providers/providers.dart';
import '../../emergency/providers/emergency_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  void _handleLogout(BuildContext context, WidgetRef ref) async {
    await ref.read(authNotifierProvider.notifier).logout();
    await ref.read(emergencyNotifierProvider.notifier).clearActiveSession();
    if (context.mounted) {
      context.go('/welcome');
    }
  }

  void _handleDelink(BuildContext context, WidgetRef ref) async {
    final userId = ref.read(persistenceServiceProvider).getUserId();
    if (userId == null) return;

    // Show confirmation with warning
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        title: const Text(
          'Delink Life Tag?',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        content: const Text(
          'You will stop receiving emergency alerts for this tag. This action cannot be undone without the original Tag Code.',
          style: TextStyle(height: 1.5, fontWeight: FontWeight.w500),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.w700)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              final success = await ref.read(tagNotifierProvider.notifier).delinkTag(int.parse(userId));
              if (success && context.mounted) {
                context.pop(); // Go back to home
              }
            },
            child: const Text('Delink', style: TextStyle(color: Color(0xFFE11D48), fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tagState = ref.watch(tagNotifierProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FBFF),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft, color: Color(0xFF1E293B)),
          onPressed: () => context.pop(),
        ),
        title: const Text(
          'Settings',
          style: TextStyle(color: Color(0xFF1E293B), fontWeight: FontWeight.w900, fontSize: 18),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 8, bottom: 12),
            child: Text(
              'Account',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFF64748B), letterSpacing: 0.5),
            ),
          ),
          if (!kOnlineBuild) _buildSettingsItem(
            icon: LucideIcons.server,
            title: 'Server (offline demo)',
            onTap: () => showServerSettingsDialog(context, ref),
            isDestructive: false,
          ),
          _buildSettingsItem(
            icon: LucideIcons.logOut,
            title: 'Log Out',
            onTap: () => _handleLogout(context, ref),
            isDestructive: false,
          ),
          const SizedBox(height: 32),
          const Padding(
            padding: EdgeInsets.only(left: 8, bottom: 12),
            child: Text(
              'Tag Management',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFF64748B), letterSpacing: 0.5),
            ),
          ),
          _buildSettingsItem(
            icon: LucideIcons.unplug,
            title: 'Delink Life Tag',
            onTap: tagState.isLinked ? () => _handleDelink(context, ref) : null,
            isDestructive: true,
            enabled: tagState.isLinked,
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsItem({
    required IconData icon,
    required String title,
    required VoidCallback? onTap,
    required bool isDestructive,
    bool enabled = true,
  }) {
    final color = isDestructive ? const Color(0xFFE11D48) : const Color(0xFF1E293B);
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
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
      child: ListTile(
        onTap: onTap,
        enabled: enabled,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        leading: Icon(icon, color: enabled ? color : color.withOpacity(0.3), size: 20),
        title: Text(
          title,
          style: TextStyle(
            color: enabled ? color : color.withOpacity(0.3),
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
        ),
        trailing: Icon(LucideIcons.chevronRight, size: 16, color: const Color(0xFFCBD5E1).withOpacity(enabled ? 1 : 0.3)),
      ),
    );
  }
}
