import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import 'dart:ui';
import '/custom_code/widgets/index.dart' as custom_widgets;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'send_love_token_page_model.dart';
export 'send_love_token_page_model.dart';

/// Send a love token to a member by @handle using Stripe Checkout.
class SendLoveTokenPageWidget extends StatefulWidget {
  const SendLoveTokenPageWidget({
    super.key,
    this.preselected,
    this.preUid,
    this.preHandle,
    this.preAvatar,
    this.preVerified,
  });

  /// True when the recipient was already looked up.
  final bool? preselected;

  /// Recipient uid.
  final String? preUid;

  /// Recipient @handle.
  final String? preHandle;

  /// Recipient avatar url.
  final String? preAvatar;

  /// Recipient payouts ready.
  final bool? preVerified;

  static String routeName = 'SendLoveTokenPage';
  static String routePath = '/send-love-token';

  @override
  State<SendLoveTokenPageWidget> createState() =>
      _SendLoveTokenPageWidgetState();
}

class _SendLoveTokenPageWidgetState extends State<SendLoveTokenPageWidget> {
  late SendLoveTokenPageModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => SendLoveTokenPageModel());

    // On page load action.
    SchedulerBinding.instance.addPostFrameCallback((_) async {
      if (widget!.preselected == true) {
        _model.recipientUid = widget!.preUid;
        safeSetState(() {});
        _model.recipientHandle = widget!.preHandle;
        safeSetState(() {});
        _model.recipientAvatar = widget!.preAvatar;
        safeSetState(() {});
        _model.recipientVerified = widget!.preVerified;
        safeSetState(() {});
        _model.recipientFound = true;
        safeSetState(() {});
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) => safeSetState(() {}));
  }

  @override
  void dispose() {
    _model.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: Scaffold(
        key: scaffoldKey,
        backgroundColor: FlutterFlowTheme.of(context).primaryBackground,
        body: SafeArea(
          top: true,
          child: Container(
            width: double.infinity,
            height: double.infinity,
            decoration: BoxDecoration(
              color: FlutterFlowTheme.of(context).primaryBackground,
            ),
            child: Padding(
              padding: EdgeInsetsDirectional.fromSTEB(20.0, 16.0, 20.0, 0.0),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: (FFMainAxisAlignment.start).flutterValue,
                  crossAxisAlignment: (FFCrossAxisAlignment.start).flutterValue,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Container(
                      child: custom_widgets.PitchSendRedirect(),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.max,
                      mainAxisAlignment:
                          (FFMainAxisAlignment.start).flutterValue,
                      crossAxisAlignment:
                          (FFCrossAxisAlignment.center).flutterValue,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        InkWell(
                          splashColor: Colors.transparent,
                          focusColor: Colors.transparent,
                          hoverColor: Colors.transparent,
                          highlightColor: Colors.transparent,
                          onTap: () async {
                            HapticFeedback.lightImpact();
                            context.pop();
                          },
                          child: Container(
                            width: 40.0,
                            height: 40.0,
                            decoration: BoxDecoration(
                              color: FlutterFlowTheme.of(context).tertiary,
                              borderRadius: BorderRadius.circular(20.0),
                            ),
                            alignment: AlignmentDirectional(0.0, 0.0),
                            child: Icon(
                              Icons.arrow_back_ios_new,
                              color: FlutterFlowTheme.of(context).primary,
                              size: 20.0,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Container(
                      height: 16.0,
                    ),
                    Container(
                      child: custom_widgets.PrivateLoveFlow(
                        preAvatar: widget!.preAvatar,
                        preHandle: widget!.preHandle,
                        preUid: widget!.preUid,
                        preVerified: widget!.preVerified,
                        preselected: widget!.preselected,
                      ),
                    ),
                    Container(
                      height: 160.0,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
