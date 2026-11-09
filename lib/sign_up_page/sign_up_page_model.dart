import '/auth/firebase_auth/auth_util.dart';
import '/backend/backend.dart';
import '/components/gold_button_widget.dart';
import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import 'dart:ui';
import '/flutter_flow/custom_functions.dart' as functions;
import '/index.dart';
import 'package:cloud_firestore/cloud_firestore.dart' hide Type;
import 'sign_up_page_widget.dart' show SignUpPageWidget;
import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

class SignUpPageModel extends FlutterFlowModel<SignUpPageWidget> {
  ///  State fields for stateful widgets in this page.

  // State field(s) for FullNameField widget.
  FocusNode? fullNameFieldFocusNode;
  TextEditingController? fullNameFieldTextController;
  String? Function(BuildContext, String?)? fullNameFieldTextControllerValidator;
  // State field(s) for UsernameField widget.
  FocusNode? usernameFieldFocusNode;
  TextEditingController? usernameFieldTextController;
  String? Function(BuildContext, String?)? usernameFieldTextControllerValidator;
  // State field(s) for EmailField widget.
  FocusNode? emailFieldFocusNode;
  TextEditingController? emailFieldTextController;
  String? Function(BuildContext, String?)? emailFieldTextControllerValidator;
  // State field(s) for PasswordField widget.
  late FocusNode passwordFieldPasswordVisibilityFocusNode;
  FocusNode? passwordFieldFocusNode;
  TextEditingController? passwordFieldTextController;
  late bool passwordFieldVisibility;
  String? Function(BuildContext, String?)? passwordFieldTextControllerValidator;
  // State field(s) for ConfirmPasswordField widget.
  late FocusNode confirmPasswordFieldPasswordVisibilityFocusNode;
  FocusNode? confirmPasswordFieldFocusNode;
  TextEditingController? confirmPasswordFieldTextController;
  late bool confirmPasswordFieldVisibility;
  String? Function(BuildContext, String?)?
      confirmPasswordFieldTextControllerValidator;
  // State field(s) for ActivationSwitch widget.
  bool? activationSwitchValue;
  // State field(s) for TermsCheck widget.
  bool? termsCheckValue;
  // Stores action output result for [Firestore Query - Query a collection] action in SignUpPageGoldTap0 widget.
  List<UsernamesRecord>? taken;
  // Stores action output result for [Backend Call - Create Document] action in SignUpPageGoldTap0 widget.
  UsernamesRecord? document;
  // Stores action output result for [Backend Call - Create Document] action in SignUpPageGoldTap0 widget.
  PublicProfilesRecord? document2;
  // Model for GoldButton.
  late GoldButtonModel goldButtonModel;

  @override
  void initState(BuildContext context) {
    passwordFieldPasswordVisibilityFocusNode = FocusNode();
    passwordFieldVisibility = false;
    confirmPasswordFieldPasswordVisibilityFocusNode = FocusNode();
    confirmPasswordFieldVisibility = false;
    goldButtonModel = createModel(context, () => GoldButtonModel());
  }

  @override
  void dispose() {
    fullNameFieldFocusNode?.dispose();
    fullNameFieldTextController?.dispose();

    usernameFieldFocusNode?.dispose();
    usernameFieldTextController?.dispose();

    emailFieldFocusNode?.dispose();
    emailFieldTextController?.dispose();

    passwordFieldFocusNode?.dispose();
    passwordFieldTextController?.dispose();
    passwordFieldPasswordVisibilityFocusNode.dispose();
    confirmPasswordFieldFocusNode?.dispose();
    confirmPasswordFieldTextController?.dispose();
    confirmPasswordFieldPasswordVisibilityFocusNode.dispose();
    goldButtonModel.dispose();
  }
}
