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

import '/custom_code/widgets/memorial_center.dart';
import 'package:go_router/go_router.dart';

class ProtectTools extends StatelessWidget {
  const ProtectTools({super.key, this.width, this.height});
  final double? width, height;
  static const tools = [
    ('Power of Attorney', Icons.gavel_outlined, 'PowerOfAttorneyPage'),
    ('Mutual Aid Ledger', Icons.handshake_outlined, 'MutualAidLedgerPage'),
    ('Send a Love Token', Icons.favorite_border, 'SendLoveTokenPage'),
    ('Request Help', Icons.health_and_safety_outlined, 'CrisisRequestPage'),
  ];
  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    Widget tile(int i) => Expanded(
          child: Material(
            color: theme.secondaryBackground,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => context.pushNamed(tools[i].$3),
              child: Container(
                height: 118,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: theme.primary.withOpacity(0.35)),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: theme.primary.withOpacity(0.16),
                          border: Border.all(
                              color: theme.primary.withOpacity(0.6))),
                      child: Icon(tools[i].$2, color: theme.primary, size: 22),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      tools[i].$1,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFFF5F1E6),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const BeneficiariesCard(),
        const SizedBox(height: 20),
        for (final i in [0, 2])
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [tile(i), const SizedBox(width: 12), tile(i + 1)],
            ),
          ),
        for (final item in const [
          ('My Requests', 'MyCrisisRequestsPage'),
          ('Partner directory', 'PartnerDirectoryPage'),
        ])
          ListTile(
            title: Text(item.$1, style: TextStyle(color: theme.primary)),
            trailing: Icon(Icons.chevron_right, color: theme.primary),
            onTap: () => context.pushNamed(item.$2),
          ),
        const SizedBox(height: 12),
        const MemorialCenter(),
      ],
    );
  }
}
