import '/auth/firebase_auth/auth_util.dart';
import '/backend/backend.dart';
import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_drop_down.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import '/flutter_flow/form_field_controller.dart';
import 'dart:ui';
import '/custom_code/actions/index.dart' as actions;
import 'package:cloud_firestore/cloud_firestore.dart' hide Type;
import 'power_of_attorney_page_widget.dart' show PowerOfAttorneyPageWidget;
import 'package:easy_debounce/easy_debounce.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

class PowerOfAttorneyPageModel
    extends FlutterFlowModel<PowerOfAttorneyPageWidget> {
  ///  Local state fields for this page.

  bool? startImmediately = false;

  String? tName = '';

  String? tRel = '';

  String? tPhone = '';

  String? tEmail = '';

  String? tAuthority = 'Financial';

  ///  State fields for stateful widgets in this page.

  // State field(s) for NameFieldInput widget.
  FocusNode? nameFieldInputFocusNode;
  TextEditingController? nameFieldInputTextController;
  String? Function(BuildContext, String?)?
      nameFieldInputTextControllerValidator;
  // State field(s) for RelationFieldInput widget.
  FocusNode? relationFieldInputFocusNode;
  TextEditingController? relationFieldInputTextController;
  String? Function(BuildContext, String?)?
      relationFieldInputTextControllerValidator;
  // State field(s) for PhoneFieldInput widget.
  FocusNode? phoneFieldInputFocusNode;
  TextEditingController? phoneFieldInputTextController;
  String? Function(BuildContext, String?)?
      phoneFieldInputTextControllerValidator;
  // State field(s) for EmailFieldInput widget.
  FocusNode? emailFieldInputFocusNode;
  TextEditingController? emailFieldInputTextController;
  String? Function(BuildContext, String?)?
      emailFieldInputTextControllerValidator;
  // State field(s) for AuthorityDropdown widget.
  String? authorityDropdownValue;
  FormFieldController<String>? authorityDropdownValueController;
  // Stores action output result for [Custom Action - demoGuard] action in Btn_poasave widget.
  bool? demoBlocked;
  // Stores action output result for [Backend Call - Create Document] action in Btn_poasave widget.
  TrustedPersonsRecord? document;

  @override
  void initState(BuildContext context) {}

  @override
  void dispose() {
    nameFieldInputFocusNode?.dispose();
    nameFieldInputTextController?.dispose();

    relationFieldInputFocusNode?.dispose();
    relationFieldInputTextController?.dispose();

    phoneFieldInputFocusNode?.dispose();
    phoneFieldInputTextController?.dispose();

    emailFieldInputFocusNode?.dispose();
    emailFieldInputTextController?.dispose();
  }
}
