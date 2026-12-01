import '/auth/firebase_auth/auth_util.dart';
import '/backend/backend.dart';
import '/components/crisis_safety_banner_widget.dart';
import '/components/crisis_status_chip_widget.dart';
import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import 'dart:ui';
import '/custom_code/actions/index.dart' as actions;
import '/flutter_flow/custom_functions.dart' as functions;
import 'crisis_admin_detail_page_widget.dart' show CrisisAdminDetailPageWidget;
import 'package:cloud_firestore/cloud_firestore.dart' hide Type;
import 'package:easy_debounce/easy_debounce.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

class CrisisAdminDetailPageModel
    extends FlutterFlowModel<CrisisAdminDetailPageWidget> {
  ///  Local state fields for this page.

  String? adminNote = '';

  String? voucherService = '';

  String? voucherValue = '';

  String? voucherCode = '';

  ///  State fields for stateful widgets in this page.

  // Model for CrisisSafetyBanner.
  late CrisisSafetyBannerModel crisisSafetyBannerModel;
  // Model for CrisisStatusChip.
  late CrisisStatusChipModel crisisStatusChipModel;
  // State field(s) for AdminNoteField widget.
  FocusNode? adminNoteFieldFocusNode;
  TextEditingController? adminNoteFieldTextController;
  String? Function(BuildContext, String?)?
      adminNoteFieldTextControllerValidator;
  // State field(s) for VoucherServiceField widget.
  FocusNode? voucherServiceFieldFocusNode;
  TextEditingController? voucherServiceFieldTextController;
  String? Function(BuildContext, String?)?
      voucherServiceFieldTextControllerValidator;
  // State field(s) for VoucherValueField widget.
  FocusNode? voucherValueFieldFocusNode;
  TextEditingController? voucherValueFieldTextController;
  String? Function(BuildContext, String?)?
      voucherValueFieldTextControllerValidator;
  // Stores action output result for [Custom Action - demoGuard] action in MarkInReviewBtn widget.
  bool? demoBlocked;
  // Stores action output result for [Custom Action - demoGuard] action in ApproveBtn widget.
  bool? demoBlocked2;
  // Stores action output result for [Custom Action - demoGuard] action in CloseBtn widget.
  bool? demoBlocked3;

  @override
  void initState(BuildContext context) {
    crisisSafetyBannerModel =
        createModel(context, () => CrisisSafetyBannerModel());
    crisisStatusChipModel = createModel(context, () => CrisisStatusChipModel());
  }

  @override
  void dispose() {
    crisisSafetyBannerModel.dispose();
    crisisStatusChipModel.dispose();
    adminNoteFieldFocusNode?.dispose();
    adminNoteFieldTextController?.dispose();

    voucherServiceFieldFocusNode?.dispose();
    voucherServiceFieldTextController?.dispose();

    voucherValueFieldFocusNode?.dispose();
    voucherValueFieldTextController?.dispose();
  }
}
