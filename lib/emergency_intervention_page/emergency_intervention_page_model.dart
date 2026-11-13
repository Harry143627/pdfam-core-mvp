import '/components/section_header_widget.dart';
import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import 'dart:ui';
import '/index.dart';
import 'emergency_intervention_page_widget.dart'
    show EmergencyInterventionPageWidget;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:percent_indicator/percent_indicator.dart';
import 'package:provider/provider.dart';

class EmergencyInterventionPageModel
    extends FlutterFlowModel<EmergencyInterventionPageWidget> {
  ///  Local state fields for this page.

  bool? check1 = true;

  bool? check2 = false;

  bool? check3 = false;

  bool? check4 = false;

  int? doneCount = 1;

  ///  State fields for stateful widgets in this page.

  // State field(s) for ZipField widget.
  FocusNode? zipFieldFocusNode;
  TextEditingController? zipFieldTextController;
  String? Function(BuildContext, String?)? zipFieldTextControllerValidator;
  // Model for SectionHeader.
  late SectionHeaderModel sectionHeaderModel;
  // State field(s) for Check1 widget.
  bool? check1Value;
  // State field(s) for Check2 widget.
  bool? check2Value;
  // State field(s) for Check3 widget.
  bool? check3Value;
  // State field(s) for Check4 widget.
  bool? check4Value;

  @override
  void initState(BuildContext context) {
    sectionHeaderModel = createModel(context, () => SectionHeaderModel());
  }

  @override
  void dispose() {
    zipFieldFocusNode?.dispose();
    zipFieldTextController?.dispose();

    sectionHeaderModel.dispose();
  }
}
