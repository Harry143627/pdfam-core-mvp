import '/components/gold_button_widget.dart';
import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_choice_chips.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import '/flutter_flow/form_field_controller.dart';
import 'dart:ui';
import '/index.dart';
import 'insurance_marketplace_page_widget.dart'
    show InsuranceMarketplacePageWidget;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

class InsuranceMarketplacePageModel
    extends FlutterFlowModel<InsuranceMarketplacePageWidget> {
  ///  Local state fields for this page.

  String? planFilter = 'all';

  ///  State fields for stateful widgets in this page.

  // State field(s) for Chip widget.
  FormFieldController<List<String>>? chipValueController1;
  String? get chipValue1 => chipValueController1?.value?.firstOrNull;
  set chipValue1(String? val) =>
      chipValueController1?.value = val != null ? [val] : [];
  // State field(s) for Chip widget.
  FormFieldController<List<String>>? chipValueController2;
  String? get chipValue2 => chipValueController2?.value?.firstOrNull;
  set chipValue2(String? val) =>
      chipValueController2?.value = val != null ? [val] : [];
  // State field(s) for Chip widget.
  FormFieldController<List<String>>? chipValueController3;
  String? get chipValue3 => chipValueController3?.value?.firstOrNull;
  set chipValue3(String? val) =>
      chipValueController3?.value = val != null ? [val] : [];
  // State field(s) for Chip widget.
  FormFieldController<List<String>>? chipValueController4;
  String? get chipValue4 => chipValueController4?.value?.firstOrNull;
  set chipValue4(String? val) =>
      chipValueController4?.value = val != null ? [val] : [];
  // Model for GoldButton.
  late GoldButtonModel goldButtonModel;

  @override
  void initState(BuildContext context) {
    goldButtonModel = createModel(context, () => GoldButtonModel());
  }

  @override
  void dispose() {
    goldButtonModel.dispose();
  }
}
