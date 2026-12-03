import '/auth/firebase_auth/auth_util.dart';
import '/backend/backend.dart';
import '/components/crisis_safety_banner_widget.dart';
import '/components/crisis_status_chip_widget.dart';
import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import 'dart:ui';
import '/custom_code/widgets/index.dart' as custom_widgets;
import '/flutter_flow/custom_functions.dart' as functions;
import '/index.dart';
import 'my_crisis_requests_page_widget.dart' show MyCrisisRequestsPageWidget;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

class MyCrisisRequestsPageModel
    extends FlutterFlowModel<MyCrisisRequestsPageWidget> {
  ///  State fields for stateful widgets in this page.

  // Model for CrisisSafetyBanner.
  late CrisisSafetyBannerModel crisisSafetyBannerModel;
  // Models for CrisisStatusChip.
  late FlutterFlowDynamicModels<CrisisStatusChipModel> crisisStatusChipModels;

  @override
  void initState(BuildContext context) {
    crisisSafetyBannerModel =
        createModel(context, () => CrisisSafetyBannerModel());
    crisisStatusChipModels =
        FlutterFlowDynamicModels(() => CrisisStatusChipModel());
  }

  @override
  void dispose() {
    crisisSafetyBannerModel.dispose();
    crisisStatusChipModels.dispose();
  }
}
