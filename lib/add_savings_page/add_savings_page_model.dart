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
import '/flutter_flow/custom_functions.dart' as functions;
import 'add_savings_page_widget.dart' show AddSavingsPageWidget;
import 'package:cloud_firestore/cloud_firestore.dart' hide Type;
import 'package:easy_debounce/easy_debounce.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

class AddSavingsPageModel extends FlutterFlowModel<AddSavingsPageWidget> {
  ///  Local state fields for this page.

  String? amount = '';

  String? frequency = 'One time';

  double? amountValue = 0.0;

  ///  State fields for stateful widgets in this page.

  final formKey = GlobalKey<FormState>();
  // State field(s) for AmountField widget.
  FocusNode? amountFieldFocusNode;
  TextEditingController? amountFieldTextController;
  String? Function(BuildContext, String?)? amountFieldTextControllerValidator;
  String? _amountFieldTextControllerValidator(
      BuildContext context, String? val) {
    if (val == null || val.isEmpty) {
      return 'Enter an amount';
    }

    return null;
  }

  // State field(s) for FrequencyDropdown widget.
  String? frequencyDropdownValue;
  FormFieldController<String>? frequencyDropdownValueController;
  // Stores action output result for [Custom Action - demoGuard] action in Btn_addtosav widget.
  bool? demoBlocked;
  // Stores action output result for [Backend Call - Read Document] action in Btn_addtosav widget.
  UsersRecord? meDoc;
  // Stores action output result for [Backend Call - Create Document] action in Btn_addtosav widget.
  SavingsDepositsRecord? document;

  @override
  void initState(BuildContext context) {
    amountFieldTextControllerValidator = _amountFieldTextControllerValidator;
  }

  @override
  void dispose() {
    amountFieldFocusNode?.dispose();
    amountFieldTextController?.dispose();
  }
}
