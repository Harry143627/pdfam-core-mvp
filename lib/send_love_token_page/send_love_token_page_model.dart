import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import 'dart:ui';
import '/custom_code/widgets/index.dart' as custom_widgets;
import 'send_love_token_page_widget.dart' show SendLoveTokenPageWidget;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

class SendLoveTokenPageModel extends FlutterFlowModel<SendLoveTokenPageWidget> {
  ///  Local state fields for this page.

  String? recipientUid = '';

  String? recipientHandle = '';

  String? recipientAvatar = '';

  bool? recipientVerified = false;

  bool? recipientFound = false;

  int? amountCents = 2500;

  String? customAmountText = '';

  String? note = '';

  bool? coverFee = false;

  bool? busy = false;

  @override
  void initState(BuildContext context) {}

  @override
  void dispose() {}
}
