import '/auth/firebase_auth/auth_util.dart';
import '/backend/backend.dart';
import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import 'dart:ui';
import '/custom_code/actions/index.dart' as actions;
import '/custom_code/widgets/index.dart' as custom_widgets;
import '/flutter_flow/custom_functions.dart' as functions;
import '/index.dart';
import 'package:cloud_firestore/cloud_firestore.dart' hide Type;
import 'profile_page_widget.dart' show ProfilePageWidget;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

class ProfilePageModel extends FlutterFlowModel<ProfilePageWidget> {
  ///  Local state fields for this page.

  String? photoUrl = '';

  bool? payoutVerified = false;

  ///  State fields for stateful widgets in this page.

  // Stores action output result for [Backend Call - Read Document] action in ProfilePage widget.
  UsersRecord? me;
  // Stores action output result for [Custom Action - refreshPayoutStatus] action in ProfilePage widget.
  bool? verifiedNow;
  // Stores action output result for [Custom Action - startPayoutOnboarding] action in ActivatePayoutsBtn widget.
  String? onbJson;
  // Stores action output result for [Custom Action - refreshPayoutStatusDetail] action in RefreshStatusBtn widget.
  String? refreshJson;
  // State field(s) for ActivationSwitch widget.
  bool? activationSwitchValue;

  @override
  void initState(BuildContext context) {}

  @override
  void dispose() {}
}
