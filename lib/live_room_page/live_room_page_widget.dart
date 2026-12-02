import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_icon_button.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import 'dart:ui';
import '/custom_code/widgets/index.dart' as custom_widgets;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'live_room_page_model.dart';
export 'live_room_page_model.dart';

/// Live room: stream, chat, hearts, hands, report and love tokens.
class LiveRoomPageWidget extends StatefulWidget {
  const LiveRoomPageWidget({
    super.key,
    String? sessionId,
    String? channelName,
    String? appId,
    String? token,
    int? agoraUid,
    String? role,
    String? mode,
  })  : this.sessionId = sessionId ?? '',
        this.channelName = channelName ?? '',
        this.appId = appId ?? '',
        this.token = token ?? '',
        this.agoraUid = agoraUid ?? 0,
        this.role = role ?? '',
        this.mode = mode ?? '';

  final String sessionId;
  final String channelName;
  final String appId;
  final String token;
  final int agoraUid;
  final String role;
  final String mode;

  static String routeName = 'LiveRoomPage';
  static String routePath = '/live-room';

  @override
  State<LiveRoomPageWidget> createState() => _LiveRoomPageWidgetState();
}

class _LiveRoomPageWidgetState extends State<LiveRoomPageWidget> {
  late LiveRoomPageModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => LiveRoomPageModel());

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
            child: Padding(
              padding: EdgeInsetsDirectional.fromSTEB(20.0, 16.0, 20.0, 0.0),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: (FFMainAxisAlignment.start).flutterValue,
                  crossAxisAlignment: (FFCrossAxisAlignment.start).flutterValue,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.max,
                      mainAxisAlignment:
                          (FFMainAxisAlignment.start).flutterValue,
                      crossAxisAlignment:
                          (FFCrossAxisAlignment.center).flutterValue,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        FlutterFlowIconButton(
                          buttonSize: 40.0,
                          icon: Icon(
                            Icons.arrow_back,
                            color: Colors.white,
                            size: 24.0,
                          ),
                          onPressed: () async {
                            HapticFeedback.lightImpact();
                            context.pop();
                          },
                        ),
                        Expanded(
                          flex: 1,
                          child: Text(
                            'Live Room',
                            maxLines: 1,
                            style: FlutterFlowTheme.of(context)
                                .headlineMedium
                                .override(
                                  font: GoogleFonts.inter(
                                    fontWeight: FlutterFlowTheme.of(context)
                                        .headlineMedium
                                        .fontWeight,
                                    fontStyle: FlutterFlowTheme.of(context)
                                        .headlineMedium
                                        .fontStyle,
                                  ),
                                  color: Colors.white,
                                  letterSpacing: FlutterFlowTheme.of(context)
                                      .headlineMedium
                                      .letterSpacing,
                                  fontWeight: FlutterFlowTheme.of(context)
                                      .headlineMedium
                                      .fontWeight,
                                  fontStyle: FlutterFlowTheme.of(context)
                                      .headlineMedium
                                      .fontStyle,
                                ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ].divide(SizedBox(width: 8.0)),
                    ),
                    Container(
                      width: double.infinity,
                      height: 260.0,
                      child: Container(
                        child: custom_widgets.LiveStreamView(
                          sessionId: widget!.sessionId,
                          channelName: widget!.channelName,
                          appId: widget!.appId,
                          token: widget!.token,
                          agoraUid: widget!.agoraUid,
                          role: widget!.role,
                          mode: widget!.mode,
                        ),
                      ),
                    ),
                    Container(
                      child: custom_widgets.LiveRoomPanel(
                        sessionId: widget!.sessionId,
                      ),
                    ),
                    Container(
                      height: 160.0,
                    ),
                  ].divide(SizedBox(height: 12.0)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
