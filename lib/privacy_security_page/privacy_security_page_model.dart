import '/auth/firebase_auth/auth_util.dart';
import '/backend/backend.dart';
import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import 'dart:ui';
import '/custom_code/actions/index.dart' as actions;
import '/index.dart';
import 'package:cloud_firestore/cloud_firestore.dart' hide Type;
import 'privacy_security_page_widget.dart' show PrivacySecurityPageWidget;
import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

class PrivacySecurityPageModel
    extends FlutterFlowModel<PrivacySecurityPageWidget> {
  ///  Local state fields for this page.

  bool? hideActivity = true;

  bool? pinVault = true;

  bool? twoStep = false;

  bool? viewerCountsOnly = true;

  ///  State fields for stateful widgets in this page.

  // State field(s) for hideActivitySwitch widget.
  bool? hideActivitySwitchValue;
  // State field(s) for pinVaultSwitch widget.
  bool? pinVaultSwitchValue;
  // State field(s) for twoStepSwitch widget.
  bool? twoStepSwitchValue;
  // State field(s) for viewerCountsOnlySwitch widget.
  bool? viewerCountsOnlySwitchValue;
  // Stores action output result for [Custom Action - demoGuard] action in Btn_deleteacct widget.
  bool? demoBlocked;
  // Stores action output result for [Firestore Query - Query a collection] action in Btn_deleteacct widget.
  UsernamesRecord? myUsername;
  // Stores action output result for [Firestore Query - Query a collection] action in Btn_deleteacct widget.
  PublicProfilesRecord? myPublic;

  @override
  void initState(BuildContext context) {}

  @override
  void dispose() {}
}
