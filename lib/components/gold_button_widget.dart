import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'gold_button_model.dart';
export 'gold_button_model.dart';

/// Primary champagne-gold gradient button.
class GoldButtonWidget extends StatefulWidget {
  const GoldButtonWidget({
    super.key,
    this.label,
  });

  final String? label;

  @override
  State<GoldButtonWidget> createState() => _GoldButtonWidgetState();
}

class _GoldButtonWidgetState extends State<GoldButtonWidget> {
  late GoldButtonModel _model;

  @override
  void setState(VoidCallback callback) {
    super.setState(callback);
    _model.onUpdate();
  }

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => GoldButtonModel());

    WidgetsBinding.instance.addPostFrameCallback((_) => safeSetState(() {}));
  }

  @override
  void dispose() {
    _model.maybeDispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FFButtonWidget(
      onPressed: () async {
        HapticFeedback.lightImpact();
      },
      text: valueOrDefault<String>(widget!.label, ''),
      options: FFButtonOptions(
        width: double.infinity,
        height: 54.0,
        padding: EdgeInsetsDirectional.fromSTEB(0.0, 0.0, 0.0, 0.0),
        iconPadding: EdgeInsetsDirectional.fromSTEB(0.0, 0.0, 0.0, 0.0),
        color: FlutterFlowTheme.of(context).primary,
        textStyle: TextStyle(
          color: Color(0xFF060E1F),
        ),
        borderRadius: BorderRadius.circular(16.0),
      ),
    );
  }
}
