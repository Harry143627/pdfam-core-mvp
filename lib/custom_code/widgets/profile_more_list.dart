// Automatic FlutterFlow imports
import '/backend/backend.dart';
import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/widgets/index.dart'; // Imports other custom widgets
import '/custom_code/actions/index.dart'; // Imports custom actions
import '/flutter_flow/custom_functions.dart'; // Imports custom functions
import 'package:flutter/material.dart' hide RepeatMode;
// Begin custom widget code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

import '/custom_code/widgets/chat_center.dart';
import '/custom_code/widgets/memorial_center.dart';
import 'package:go_router/go_router.dart';

/// Profile shortcuts: Account, My Plans and Help rows.
class ProfileMoreList extends StatelessWidget {
  const ProfileMoreList({super.key, this.width, this.height});
  final double? width, height;

  static const Color _gold = Color(0xFFE5C185);
  static const Color _card = Color(0xFF161D45);
  static const Color _muted = Color(0xFFA0A5C2);

  Widget _head(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 10, top: 6),
        child: Text(t,
            style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: Colors.white)),
      );

  Widget _row(
          BuildContext context, IconData icon, String label, String route) =>
      GestureDetector(
        onTap: () => context.pushNamed(route),
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
              color: _card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _gold.withOpacity(0.25))),
          child: Row(children: [
            Icon(icon, color: _gold, size: 22),
            const SizedBox(width: 14),
            Expanded(
                child: Text(label,
                    style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: Colors.white))),
            const Icon(Icons.chevron_right, color: _muted, size: 20),
          ]),
        ),
      );

  Widget _tapRow(IconData icon, String label, VoidCallback onTap) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
              color: _card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _gold.withOpacity(0.25))),
          child: Row(children: [
            Icon(icon, color: _gold, size: 22),
            const SizedBox(width: 14),
            Expanded(
                child: Text(label,
                    style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: Colors.white))),
            const Icon(Icons.chevron_right, color: _muted, size: 20),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _head('Account'),
      _row(context, Icons.person_outline, 'Account details', 'EditProfilePage'),
      _tapRow(Icons.chat_bubble_outline, 'Direct Messages',
          () => pdfamOpenMessages(context)),
      _row(context, Icons.notifications_none, 'Notifications',
          'NotificationsPage'),
      const SizedBox(height: 8),
      _head('My Plans'),
      _row(
          context, Icons.event_note_outlined, 'Plan Ahead', 'PreNeedSetupPage'),
      const MemorialCenter(),
      const SizedBox(height: 8),
      _head('Help'),
      _row(context, Icons.help_outline, 'Help Center', 'HelpCenterPage'),
      _row(context, Icons.info_outline, 'About PDFAM', 'AboutPage'),
    ]);
  }
}
