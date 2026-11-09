import '/components/section_header_widget.dart';
import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import 'dart:ui';
import 'help_center_page_widget.dart' show HelpCenterPageWidget;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

class HelpCenterPageModel extends FlutterFlowModel<HelpCenterPageWidget> {
  ///  Local state fields for this page.

  bool? faq0 = false;

  bool? faq1 = false;

  bool? faq2 = false;

  bool? faq3 = false;

  bool? faq4 = false;

  ///  State fields for stateful widgets in this page.

  // State field(s) for HelpSearchField widget.
  FocusNode? helpSearchFieldFocusNode;
  TextEditingController? helpSearchFieldTextController;
  String? Function(BuildContext, String?)?
      helpSearchFieldTextControllerValidator;
  // Model for SectionHeader.
  late SectionHeaderModel sectionHeaderModel;

  @override
  void initState(BuildContext context) {
    sectionHeaderModel = createModel(context, () => SectionHeaderModel());
  }

  @override
  void dispose() {
    helpSearchFieldFocusNode?.dispose();
    helpSearchFieldTextController?.dispose();

    sectionHeaderModel.dispose();
  }
}
