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
import 'set_goal_page_widget.dart' show SetGoalPageWidget;
import 'package:easy_debounce/easy_debounce.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

class SetGoalPageModel extends FlutterFlowModel<SetGoalPageWidget> {
  ///  Local state fields for this page.

  String? goalDate = '6 months';

  double? goalAmount = 0.0;

  ///  State fields for stateful widgets in this page.

  final formKey = GlobalKey<FormState>();
  // State field(s) for GoalNameField widget.
  FocusNode? goalNameFieldFocusNode;
  TextEditingController? goalNameFieldTextController;
  String? Function(BuildContext, String?)? goalNameFieldTextControllerValidator;
  String? _goalNameFieldTextControllerValidator(
      BuildContext context, String? val) {
    if (val == null || val.isEmpty) {
      return 'Enter a goal name';
    }

    return null;
  }

  // State field(s) for GoalAmountField widget.
  FocusNode? goalAmountFieldFocusNode;
  TextEditingController? goalAmountFieldTextController;
  String? Function(BuildContext, String?)?
      goalAmountFieldTextControllerValidator;
  String? _goalAmountFieldTextControllerValidator(
      BuildContext context, String? val) {
    if (val == null || val.isEmpty) {
      return 'Enter an amount';
    }

    return null;
  }

  // State field(s) for TargetDateDropdown widget.
  String? targetDateDropdownValue;
  FormFieldController<String>? targetDateDropdownValueController;
  // Stores action output result for [Custom Action - demoGuard] action in Btn_savegoal widget.
  bool? demoBlocked;

  @override
  void initState(BuildContext context) {
    goalNameFieldTextControllerValidator =
        _goalNameFieldTextControllerValidator;
    goalAmountFieldTextControllerValidator =
        _goalAmountFieldTextControllerValidator;
  }

  @override
  void dispose() {
    goalNameFieldFocusNode?.dispose();
    goalNameFieldTextController?.dispose();

    goalAmountFieldFocusNode?.dispose();
    goalAmountFieldTextController?.dispose();
  }
}
