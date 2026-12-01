import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import '/flutter_flow/upload_data.dart';
import 'dart:ui';
import '/custom_code/actions/index.dart' as actions;
import '/index.dart';
import 'post_need_onboarding_page_widget.dart'
    show PostNeedOnboardingPageWidget;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

class PostNeedOnboardingPageModel
    extends FlutterFlowModel<PostNeedOnboardingPageWidget> {
  ///  Local state fields for this page.

  bool? fileAttached = false;

  ///  State fields for stateful widgets in this page.

  // State field(s) for NameField widget.
  FocusNode? nameFieldFocusNode;
  TextEditingController? nameFieldTextController;
  String? Function(BuildContext, String?)? nameFieldTextControllerValidator;
  // State field(s) for LovedOneField widget.
  FocusNode? lovedOneFieldFocusNode;
  TextEditingController? lovedOneFieldTextController;
  String? Function(BuildContext, String?)? lovedOneFieldTextControllerValidator;
  // State field(s) for RelationField widget.
  FocusNode? relationFieldFocusNode;
  TextEditingController? relationFieldTextController;
  String? Function(BuildContext, String?)? relationFieldTextControllerValidator;
  // State field(s) for DateField widget.
  FocusNode? dateFieldFocusNode;
  TextEditingController? dateFieldTextController;
  String? Function(BuildContext, String?)? dateFieldTextControllerValidator;
  // State field(s) for ZipField widget.
  FocusNode? zipFieldFocusNode;
  TextEditingController? zipFieldTextController;
  String? Function(BuildContext, String?)? zipFieldTextControllerValidator;
  // Stores action output result for [Custom Action - demoGuard] action in Btn_choosefile widget.
  bool? demoBlocked;
  bool isDataUploading_verificationDoc = false;
  FFUploadedFile uploadedLocalFile_verificationDoc =
      FFUploadedFile(bytes: Uint8List.fromList([]), originalFilename: '');

  @override
  void initState(BuildContext context) {}

  @override
  void dispose() {
    nameFieldFocusNode?.dispose();
    nameFieldTextController?.dispose();

    lovedOneFieldFocusNode?.dispose();
    lovedOneFieldTextController?.dispose();

    relationFieldFocusNode?.dispose();
    relationFieldTextController?.dispose();

    dateFieldFocusNode?.dispose();
    dateFieldTextController?.dispose();

    zipFieldFocusNode?.dispose();
    zipFieldTextController?.dispose();
  }
}
