import '/auth/firebase_auth/auth_util.dart';
import '/backend/backend.dart';
import '/components/section_header_widget.dart';
import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import 'dart:ui';
import '/index.dart';
import 'package:cloud_firestore/cloud_firestore.dart' hide Type;
import 'protection_hub_page_widget.dart' show ProtectionHubPageWidget;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

class ProtectionHubPageModel extends FlutterFlowModel<ProtectionHubPageWidget> {
  ///  State fields for stateful widgets in this page.

  // State field(s) for ProtectionSwitch widget.
  bool? protectionSwitchValue;
  // Model for SectionHeader.
  late SectionHeaderModel sectionHeaderModel;

  @override
  void initState(BuildContext context) {
    sectionHeaderModel = createModel(context, () => SectionHeaderModel());
  }

  @override
  void dispose() {
    sectionHeaderModel.dispose();
  }
}
