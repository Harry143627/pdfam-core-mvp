import '/auth/firebase_auth/auth_util.dart';
import '/backend/backend.dart';
import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import 'dart:ui';
import '/custom_code/widgets/index.dart' as custom_widgets;
import '/index.dart';
import 'package:cloud_firestore/cloud_firestore.dart' hide Type;
import 'protection_hub_page_widget.dart' show ProtectionHubPageWidget;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

class ProtectionHubPageModel extends FlutterFlowModel<ProtectionHubPageWidget> {
  ///  Local state fields for this page.

  bool? isAdmin = false;

  ///  State fields for stateful widgets in this page.

  // Stores action output result for [Backend Call - Read Document] action in ProtectionHubPage widget.
  UsersRecord? me;
  // State field(s) for ProtectionSwitch widget.
  bool? protectionSwitchValue;

  @override
  void initState(BuildContext context) {}

  @override
  void dispose() {}
}
