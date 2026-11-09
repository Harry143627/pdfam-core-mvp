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

    goldButtonModel.dispose();
  }
}
