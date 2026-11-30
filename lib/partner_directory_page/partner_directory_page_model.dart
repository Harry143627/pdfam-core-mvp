import '/backend/backend.dart';
import '/components/crisis_safety_banner_widget.dart';
import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import 'dart:ui';
import 'partner_directory_page_widget.dart' show PartnerDirectoryPageWidget;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

class PartnerDirectoryPageModel
    extends FlutterFlowModel<PartnerDirectoryPageWidget> {
  ///  Local state fields for this page.

  String? category = 'All';

  ///  State fields for stateful widgets in this page.

  // Model for CrisisSafetyBanner.
  late CrisisSafetyBannerModel crisisSafetyBannerModel;

  @override
  void initState(BuildContext context) {
    crisisSafetyBannerModel =
        createModel(context, () => CrisisSafetyBannerModel());
  }

  @override
  void dispose() {
    crisisSafetyBannerModel.dispose();
  }
}
