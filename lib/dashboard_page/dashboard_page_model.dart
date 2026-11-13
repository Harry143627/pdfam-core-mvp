import '/auth/firebase_auth/auth_util.dart';
import '/backend/backend.dart';
import '/components/section_header_widget.dart';
import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import '/flutter_flow/upload_data.dart';
import 'dart:ui';
import '/custom_code/widgets/index.dart' as custom_widgets;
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
  ///  Local state fields for this page.

  bool? photo1 = false;

  bool? photo2 = false;

  bool? photo3 = false;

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
  bool isDataUploading_cherishedUpload1 = false;
  FFUploadedFile uploadedLocalFile_cherishedUpload1 =
      FFUploadedFile(bytes: Uint8List.fromList([]), originalFilename: '');

  bool isDataUploading_cherishedUpload2 = false;
  FFUploadedFile uploadedLocalFile_cherishedUpload2 =
      FFUploadedFile(bytes: Uint8List.fromList([]), originalFilename: '');

  bool isDataUploading_cherishedUpload3 = false;
  FFUploadedFile uploadedLocalFile_cherishedUpload3 =
      FFUploadedFile(bytes: Uint8List.fromList([]), originalFilename: '');

  // Model for SectionHeader.
  late SectionHeaderModel sectionHeaderModel2;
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
