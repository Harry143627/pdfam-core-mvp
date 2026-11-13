import '/components/gold_button_widget.dart';
import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_drop_down.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import '/flutter_flow/form_field_controller.dart';
import 'dart:ui';
import 'pre_need_setup_page_widget.dart' show PreNeedSetupPageWidget;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:percent_indicator/percent_indicator.dart';
import 'package:provider/provider.dart';

class PreNeedSetupPageModel extends FlutterFlowModel<PreNeedSetupPageWidget> {
  ///  Local state fields for this page.

  int? step = 1;

  ///  State fields for stateful widgets in this page.

  // State field(s) for ServiceTypeField widget.
  FocusNode? serviceTypeFieldFocusNode;
  TextEditingController? serviceTypeFieldTextController;
  String? Function(BuildContext, String?)?
      serviceTypeFieldTextControllerValidator;
  // State field(s) for FaithDropdown widget.
  String? faithDropdownValue;
  FormFieldController<String>? faithDropdownValueController;
  // State field(s) for MusicDropdown widget.
  String? musicDropdownValue;
  FormFieldController<String>? musicDropdownValueController;
  // State field(s) for MessageField widget.
  FocusNode? messageFieldFocusNode;
  TextEditingController? messageFieldTextController;
  String? Function(BuildContext, String?)? messageFieldTextControllerValidator;
  // State field(s) for ContactNameField widget.
  FocusNode? contactNameFieldFocusNode;
  TextEditingController? contactNameFieldTextController;
  String? Function(BuildContext, String?)?
      contactNameFieldTextControllerValidator;
  // State field(s) for ContactRelationField widget.
  FocusNode? contactRelationFieldFocusNode;
  TextEditingController? contactRelationFieldTextController;
  String? Function(BuildContext, String?)?
      contactRelationFieldTextControllerValidator;
  // State field(s) for ContactPhoneField widget.
  FocusNode? contactPhoneFieldFocusNode;
  TextEditingController? contactPhoneFieldTextController;
  String? Function(BuildContext, String?)?
      contactPhoneFieldTextControllerValidator;
  // State field(s) for ContactEmailField widget.
  FocusNode? contactEmailFieldFocusNode;
  TextEditingController? contactEmailFieldTextController;
  String? Function(BuildContext, String?)?
      contactEmailFieldTextControllerValidator;
  // State field(s) for ShareWithContacts widget.
  bool? shareWithContactsValue;
  // State field(s) for YearlyReminder widget.
  bool? yearlyReminderValue;
  // State field(s) for FinancialTools widget.
  bool? financialToolsValue;
  // Model for GoldButton.
  late GoldButtonModel goldButtonModel;

  @override
  void initState(BuildContext context) {
    goldButtonModel = createModel(context, () => GoldButtonModel());
  }

  @override
  void dispose() {
    serviceTypeFieldFocusNode?.dispose();
    serviceTypeFieldTextController?.dispose();

    messageFieldFocusNode?.dispose();
    messageFieldTextController?.dispose();

    contactNameFieldFocusNode?.dispose();
    contactNameFieldTextController?.dispose();

    contactRelationFieldFocusNode?.dispose();
    contactRelationFieldTextController?.dispose();

    contactPhoneFieldFocusNode?.dispose();
    contactPhoneFieldTextController?.dispose();

    contactEmailFieldFocusNode?.dispose();
    contactEmailFieldTextController?.dispose();

    goldButtonModel.dispose();
  }
}
