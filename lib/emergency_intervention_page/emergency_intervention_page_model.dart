import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import 'dart:ui';
import '/index.dart';
import 'emergency_intervention_page_widget.dart'
    show EmergencyInterventionPageWidget;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:percent_indicator/percent_indicator.dart';
import 'package:provider/provider.dart';

class EmergencyInterventionPageModel
    extends FlutterFlowModel<EmergencyInterventionPageWidget> {
  ///  Local state fields for this page.

  bool? check1 = false;

  bool? check2 = false;

  bool? check3 = false;

  bool? check4 = false;

  int? doneCount = 1;

  ///  State fields for stateful widgets in this page.

  // State field(s) for ZipField widget.
  FocusNode? zipFieldFocusNode;
  TextEditingController? zipFieldTextController;
  String? Function(BuildContext, String?)? zipFieldTextControllerValidator;

  @override
  void initState(BuildContext context) {}

  @override
  void dispose() {
    zipFieldFocusNode?.dispose();
    zipFieldTextController?.dispose();
  }
}
