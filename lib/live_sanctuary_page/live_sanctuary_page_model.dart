import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import 'dart:ui';
import '/custom_code/actions/index.dart' as actions;
import '/custom_code/widgets/index.dart' as custom_widgets;
import '/index.dart';
import 'live_sanctuary_page_widget.dart' show LiveSanctuaryPageWidget;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

class LiveSanctuaryPageModel extends FlutterFlowModel<LiveSanctuaryPageWidget> {
  ///  Local state fields for this page.

  bool? isMuted = false;

  bool? isSoundOn = true;

  bool? loveSent = false;

  String? faith = 'Universal Mindfulness';

  @override
  void initState(BuildContext context) {}

  @override
  void dispose() {}
}
