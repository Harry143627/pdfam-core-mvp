import '/auth/firebase_auth/auth_util.dart';
import '/backend/backend.dart';
import '/components/section_header_widget.dart';
import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_choice_chips.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import '/flutter_flow/form_field_controller.dart';
import 'dart:ui';
import '/index.dart';
import 'dashboard_page_widget.dart' show DashboardPageWidget;
import 'package:cloud_firestore/cloud_firestore.dart' hide Type;
import 'package:smooth_page_indicator/smooth_page_indicator.dart'
    as smooth_page_indicator;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

class DashboardPageModel extends FlutterFlowModel<DashboardPageWidget> {
  ///  State fields for stateful widgets in this page.

  // Stores action output result for [Backend Call - Read Document] action in DashboardPage widget.
  UsersRecord? me;
  // Model for SectionHeader.
  late SectionHeaderModel sectionHeaderModel1;
  // State field(s) for CherishedPager widget.
  PageController? cherishedPagerController;

  int get cherishedPagerCurrentIndex => cherishedPagerController != null &&
          cherishedPagerController!.hasClients &&
          cherishedPagerController!.page != null
      ? cherishedPagerController!.page!.round()
      : 0;
  // Model for SectionHeader.
  late SectionHeaderModel sectionHeaderModel2;
  // State field(s) for TrackSlider widget.
  double? trackSliderValue;
  // State field(s) for Chip widget.
  FormFieldController<List<String>>? chipValueController1;
  String? get chipValue1 => chipValueController1?.value?.firstOrNull;
  set chipValue1(String? val) =>
      chipValueController1?.value = val != null ? [val] : [];
  // State field(s) for Chip widget.
  FormFieldController<List<String>>? chipValueController2;
  String? get chipValue2 => chipValueController2?.value?.firstOrNull;
  set chipValue2(String? val) =>
      chipValueController2?.value = val != null ? [val] : [];
  // State field(s) for Chip widget.
  FormFieldController<List<String>>? chipValueController3;
  String? get chipValue3 => chipValueController3?.value?.firstOrNull;
  set chipValue3(String? val) =>
      chipValueController3?.value = val != null ? [val] : [];
  // State field(s) for Chip widget.
  FormFieldController<List<String>>? chipValueController4;
  String? get chipValue4 => chipValueController4?.value?.firstOrNull;
  set chipValue4(String? val) =>
      chipValueController4?.value = val != null ? [val] : [];
  // State field(s) for Chip widget.
  FormFieldController<List<String>>? chipValueController5;
  String? get chipValue5 => chipValueController5?.value?.firstOrNull;
  set chipValue5(String? val) =>
      chipValueController5?.value = val != null ? [val] : [];
  // Model for SectionHeader.
  late SectionHeaderModel sectionHeaderModel3;

  @override
  void initState(BuildContext context) {
    sectionHeaderModel1 = createModel(context, () => SectionHeaderModel());
    sectionHeaderModel2 = createModel(context, () => SectionHeaderModel());
    sectionHeaderModel3 = createModel(context, () => SectionHeaderModel());
  }

  @override
  void dispose() {
    sectionHeaderModel1.dispose();
    sectionHeaderModel2.dispose();
    sectionHeaderModel3.dispose();
  }
}
