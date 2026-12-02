import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import 'dart:ui';
import '/custom_code/actions/index.dart' as actions;
import '/custom_code/widgets/index.dart' as custom_widgets;
import '/flutter_flow/custom_functions.dart' as functions;
import 'send_love_token_page_widget.dart' show SendLoveTokenPageWidget;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_debounce/easy_debounce.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:percent_indicator/percent_indicator.dart';
import 'package:provider/provider.dart';

class SendLoveTokenPageModel extends FlutterFlowModel<SendLoveTokenPageWidget> {
  ///  Local state fields for this page.

  String? recipientUid = '';

  String? recipientHandle = '';

  String? recipientAvatar = '';

  bool? recipientVerified = false;

  bool? recipientFound = false;

  int? amountCents = 2500;

  String? customAmountText = '';

  String? note = '';

  bool? coverFee = false;

  bool? busy = false;

  ///  State fields for stateful widgets in this page.

  // State field(s) for HandleField widget.
  FocusNode? handleFieldFocusNode;
  TextEditingController? handleFieldTextController;
  String? Function(BuildContext, String?)? handleFieldTextControllerValidator;
  // Stores action output result for [Custom Action - lookupHandle] action in FindButton widget.
  String? lk;
  // State field(s) for CustomAmountField widget.
  FocusNode? customAmountFieldFocusNode;
  TextEditingController? customAmountFieldTextController;
  String? Function(BuildContext, String?)?
      customAmountFieldTextControllerValidator;
  // State field(s) for NoteField widget.
  FocusNode? noteFieldFocusNode;
  TextEditingController? noteFieldTextController;
  String? Function(BuildContext, String?)? noteFieldTextControllerValidator;
  // State field(s) for Toggle widget.
  bool? toggleValue;
  // Stores action output result for [Custom Action - demoGuard] action in CheckoutButton widget.
  bool? demoBlocked;
  // Stores action output result for [Custom Action - createLoveTokenCheckout] action in CheckoutButton widget.
  String? co;

  @override
  void initState(BuildContext context) {}

  @override
  void dispose() {
    handleFieldFocusNode?.dispose();
    handleFieldTextController?.dispose();

    customAmountFieldFocusNode?.dispose();
    customAmountFieldTextController?.dispose();

    noteFieldFocusNode?.dispose();
    noteFieldTextController?.dispose();
  }
}
