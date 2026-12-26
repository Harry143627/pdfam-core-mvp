import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import 'dart:ui';
import '/custom_code/widgets/index.dart' as custom_widgets;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'soundscape_mixer_page_model.dart';
export 'soundscape_mixer_page_model.dart';

class SoundscapeMixerPageWidget extends StatefulWidget {
  const SoundscapeMixerPageWidget({super.key});

  static String routeName = 'SoundscapeMixerPage';
  static String routePath = '/soundscapeMixerPage';

  @override
  State<SoundscapeMixerPageWidget> createState() =>
      _SoundscapeMixerPageWidgetState();
}

class _SoundscapeMixerPageWidgetState extends State<SoundscapeMixerPageWidget> {
  late SoundscapeMixerPageModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => SoundscapeMixerPageModel());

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
              gradient: LinearGradient(
                colors: [Color(0xFF060E1F), Color(0xFF060E1F)],
                stops: [0.0, 1.0],
                begin: AlignmentDirectional(0.0, 1.0),
                end: AlignmentDirectional(0, -1.0),
              ),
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
                      child: custom_widgets.PitchDemoListener(),
                    ),
                    Container(
                      height: 4.0,
                    ),
                    Container(
                      child: custom_widgets.HealingSoundsView(),
                    ),
                    Container(
                      height: 18.0,
                    ),
                    Container(
                      height: 12.0,
                    ),
                    Container(
                      height: 12.0,
                    ),
                    Container(
                      height: 22.0,
                    ),
                    Container(
                      height: 22.0,
                    ),
                    Container(
                      height: 180.0,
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
