import '/auth/firebase_auth/auth_util.dart';
import '/backend/backend.dart';
import '/components/crisis_safety_banner_widget.dart';
import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_drop_down.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import '/flutter_flow/form_field_controller.dart';
import 'dart:ui';
import '/custom_code/actions/index.dart' as actions;
import '/flutter_flow/custom_functions.dart' as functions;
import '/index.dart';
import 'crisis_request_page_widget.dart' show CrisisRequestPageWidget;
import 'package:cloud_firestore/cloud_firestore.dart' hide Type;
import 'package:easy_debounce/easy_debounce.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

class CrisisRequestPageModel extends FlutterFlowModel<CrisisRequestPageWidget> {
  ///  Local state fields for this page.

  String? requestType = '';

  String? situationType = '';

  String? description = '';

  String? helpNeeded = '';

  String? amountText = '';

  String? urgency = '';

  String? contactMethod = 'In-app only';

  String? contactValue = '';

  String? contactTime = '';

  String? ageGroup = '';

  bool? consent = false;

  String? ownerHandle = '';

  ///  State fields for stateful widgets in this page.

  // Stores action output result for [Backend Call - Read Document] action in CrisisRequestPage widget.
  UsersRecord? meDoc;
  // Model for CrisisSafetyBanner.
  late CrisisSafetyBannerModel crisisSafetyBannerModel;
  // State field(s) for SituationDropdown widget.
  String? situationDropdownValue;
  FormFieldController<String>? situationDropdownValueController;
  // State field(s) for DescriptionField widget.
  FocusNode? descriptionFieldFocusNode;
  TextEditingController? descriptionFieldTextController;
  String? Function(BuildContext, String?)?
      descriptionFieldTextControllerValidator;
  // State field(s) for HelpField widget.
  FocusNode? helpFieldFocusNode;
  TextEditingController? helpFieldTextController;
  String? Function(BuildContext, String?)? helpFieldTextControllerValidator;
  // State field(s) for AmountField widget.
  FocusNode? amountFieldFocusNode;
  TextEditingController? amountFieldTextController;
  String? Function(BuildContext, String?)? amountFieldTextControllerValidator;
  // State field(s) for ContactMethodDropdown widget.
  String? contactMethodDropdownValue;
  FormFieldController<String>? contactMethodDropdownValueController;
  // State field(s) for ContactValueField widget.
  FocusNode? contactValueFieldFocusNode;
  TextEditingController? contactValueFieldTextController;
  String? Function(BuildContext, String?)?
      contactValueFieldTextControllerValidator;
  // State field(s) for ContactTimeField widget.
  FocusNode? contactTimeFieldFocusNode;
  TextEditingController? contactTimeFieldTextController;
  String? Function(BuildContext, String?)?
      contactTimeFieldTextControllerValidator;
  // State field(s) for ConsentCheckbox widget.
  bool? consentCheckboxValue;
  // Stores action output result for [Custom Action - demoGuard] action in SubmitCrisisBtn widget.
  bool? demoBlocked;
  // Stores action output result for [Backend Call - Create Document] action in SubmitCrisisBtn widget.
  CrisisRequestsRecord? document;

  @override
  void initState(BuildContext context) {
    crisisSafetyBannerModel =
        createModel(context, () => CrisisSafetyBannerModel());
  }

  @override
  void dispose() {
    crisisSafetyBannerModel.dispose();
    descriptionFieldFocusNode?.dispose();
    descriptionFieldTextController?.dispose();

    helpFieldFocusNode?.dispose();
    helpFieldTextController?.dispose();

    amountFieldFocusNode?.dispose();
    amountFieldTextController?.dispose();

    contactValueFieldFocusNode?.dispose();
    contactValueFieldTextController?.dispose();

    contactTimeFieldFocusNode?.dispose();
    contactTimeFieldTextController?.dispose();
  }
}
