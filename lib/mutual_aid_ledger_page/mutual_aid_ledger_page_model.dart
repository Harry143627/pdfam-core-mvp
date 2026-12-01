import '/auth/firebase_auth/auth_util.dart';
import '/backend/backend.dart';
import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_icon_button.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import 'dart:ui';
import '/custom_code/actions/index.dart' as actions;
import '/custom_code/widgets/index.dart' as custom_widgets;
import '/flutter_flow/custom_functions.dart' as functions;
import '/index.dart';
import 'mutual_aid_ledger_page_widget.dart' show MutualAidLedgerPageWidget;
import 'package:cloud_firestore/cloud_firestore.dart' hide Type;
import 'package:easy_debounce/easy_debounce.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

class MutualAidLedgerPageModel
    extends FlutterFlowModel<MutualAidLedgerPageWidget> {
  ///  Local state fields for this page.

  String? aidFilter = 'all';

  bool? showEntryForm = false;

  String? entryDirection = 'given';

  String? entryName = '';

  double? entryAmount = 0.0;

  String? entryNote = '';

  ///  State fields for stateful widgets in this page.

  // Stores action output result for [Custom Action - confirmLoveTokenPayment] action in MutualAidLedgerPage widget.
  String? confirmLoveTokenPaymentResult;
  // State field(s) for EntryNameField widget.
  FocusNode? entryNameFieldFocusNode;
  TextEditingController? entryNameFieldTextController;
  String? Function(BuildContext, String?)?
      entryNameFieldTextControllerValidator;
  // State field(s) for EntryAmountField widget.
  FocusNode? entryAmountFieldFocusNode;
  TextEditingController? entryAmountFieldTextController;
  String? Function(BuildContext, String?)?
      entryAmountFieldTextControllerValidator;
  // State field(s) for EntryNoteField widget.
  FocusNode? entryNoteFieldFocusNode;
  TextEditingController? entryNoteFieldTextController;
  String? Function(BuildContext, String?)?
      entryNoteFieldTextControllerValidator;
  // Stores action output result for [Custom Action - demoGuard] action in Btn_saveentry widget.
  bool? demoBlocked;
  // Stores action output result for [Backend Call - Create Document] action in Btn_saveentry widget.
  MutualAidTransactionsRecord? document;
  // Stores action output result for [Custom Action - demoGuard] action in RefreshLoveTokensBtn widget.
  bool? demoBlocked2;
  // Stores action output result for [Custom Action - confirmLoveTokenPayment] action in RefreshLoveTokensBtn widget.
  String? confirmLoveTokenPaymentResult2;

  @override
  void initState(BuildContext context) {}

  @override
  void dispose() {
    entryNameFieldFocusNode?.dispose();
    entryNameFieldTextController?.dispose();

    entryAmountFieldFocusNode?.dispose();
    entryAmountFieldTextController?.dispose();

    entryNoteFieldFocusNode?.dispose();
    entryNoteFieldTextController?.dispose();
  }
}
