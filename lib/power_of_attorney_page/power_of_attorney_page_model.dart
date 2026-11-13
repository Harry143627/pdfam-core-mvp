import '/components/gold_button_widget.dart';
import '/components/section_header_widget.dart';
import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_drop_down.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import '/flutter_flow/form_field_controller.dart';
import 'dart:ui';
import 'power_of_attorney_page_widget.dart' show PowerOfAttorneyPageWidget;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

class PowerOfAttorneyPageModel
    extends FlutterFlowModel<PowerOfAttorneyPageWidget> {
  ///  Local state fields for this page.

  bool? startImmediately = false;

  ///  State fields for stateful widgets in this page.

  // Model for SectionHeader.
  late SectionHeaderModel sectionHeaderModel1;
  // State field(s) for NameField widget.
  FocusNode? nameFieldFocusNode;
  TextEditingController? nameFieldTextController;
  String? Function(BuildContext, String?)? nameFieldTextControllerValidator;
  // State field(s) for RelationField widget.
  FocusNode? relationFieldFocusNode;
  TextEditingController? relationFieldTextController;
  String? Function(BuildContext, String?)? relationFieldTextControllerValidator;
  // State field(s) for PhoneField widget.
  FocusNode? phoneFieldFocusNode;
  TextEditingController? phoneFieldTextController;
  String? Function(BuildContext, String?)? phoneFieldTextControllerValidator;
  // State field(s) for EmailField widget.
  FocusNode? emailFieldFocusNode;
  TextEditingController? emailFieldTextController;
  String? Function(BuildContext, String?)? emailFieldTextControllerValidator;
  // Model for SectionHeader.
  late SectionHeaderModel sectionHeaderModel2;
  // State field(s) for AuthorityDropdown widget.
  String? authorityDropdownValue;
  FormFieldController<String>? authorityDropdownValueController;
  // Model for GoldButton.
  late GoldButtonModel goldButtonModel;

  @override
  void initState(BuildContext context) {
    sectionHeaderModel1 = createModel(context, () => SectionHeaderModel());
    sectionHeaderModel2 = createModel(context, () => SectionHeaderModel());
    goldButtonModel = createModel(context, () => GoldButtonModel());
  }

  @override
  void dispose() {
    sectionHeaderModel1.dispose();
    nameFieldFocusNode?.dispose();
    nameFieldTextController?.dispose();

    relationFieldFocusNode?.dispose();
    relationFieldTextController?.dispose();

    phoneFieldFocusNode?.dispose();
    phoneFieldTextController?.dispose();

    emailFieldFocusNode?.dispose();
    emailFieldTextController?.dispose();

    sectionHeaderModel2.dispose();
    goldButtonModel.dispose();
  }
}
