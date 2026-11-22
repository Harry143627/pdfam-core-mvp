import '/backend/backend.dart';
import '/components/crisis_safety_banner_widget.dart';
import '/components/crisis_status_chip_widget.dart';
import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import 'dart:ui';
import '/flutter_flow/custom_functions.dart' as functions;
import '/index.dart';
import 'crisis_request_detail_page_widget.dart'
    show CrisisRequestDetailPageWidget;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

class CrisisRequestDetailPageModel
    extends FlutterFlowModel<CrisisRequestDetailPageWidget> {
  ///  State fields for stateful widgets in this page.

  // Model for CrisisSafetyBanner.
  late CrisisSafetyBannerModel crisisSafetyBannerModel;
  // Model for CrisisStatusChip.
  late CrisisStatusChipModel crisisStatusChipModel;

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
  }
}
