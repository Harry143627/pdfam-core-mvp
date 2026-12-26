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

import '/auth/firebase_auth/auth_util.dart';
import 'package:go_router/go_router.dart';

class HomeIntro extends StatelessWidget {
  const HomeIntro({super.key, this.width, this.height});
  final double? width, height;
  @override
  Widget build(BuildContext context) => AuthUserStreamWidget(builder: (_) {
        final h = (currentUserDocument?.userHandle ?? '')
            .replaceFirst('@', '')
            .trim();
        return Padding(
            padding: const EdgeInsets.fromLTRB(0, 14, 0, 18),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  children: [
                    const PitchWelcomeText(),
                    Text(h.isEmpty ? '@member' : '@$h',
                        style: const TextStyle(
                            color: Color(0xFFF5F1E6),
                            fontSize: 22,
                            fontWeight: FontWeight.w700))
                  ]),
              const SizedBox(height: 8),
              const TierBadge(uid: ''),
              const PendingEmployerRedeem(),
              const SizedBox(height: 18),
              Material(
                  color: const Color(0xFFD4AF37),
                  borderRadius: BorderRadius.circular(16),
                  child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => context.pushNamed('PublicProfilePage',
                              queryParameters: {
                                'targetUid': currentUserUid,
                                'targetHandle': ''
                              }),
                      child: const Padding(
                          padding: EdgeInsets.all(16),
                          child: Row(children: [
                            Icon(Icons.visibility_outlined,
                                color: Color(0xFF060E1F)),
                            SizedBox(width: 12),
                            Expanded(
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                  Text('Preview My Legacy Page',
                                      style: TextStyle(
                                          color: Color(0xFF060E1F),
                                          fontSize: 17,
                                          fontWeight: FontWeight.bold)),
                                  Text('See how family views your page',
                                      style: TextStyle(
                                          color: Color(0xFF0C224A),
                                          fontSize: 13))
                                ])),
                            Icon(Icons.chevron_right, color: Color(0xFF060E1F))
                          ]))))
            ]));
      });
}
