import '/auth/firebase_auth/auth_util.dart';
import '/backend/backend.dart';
import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import 'dart:ui';
import '/flutter_flow/custom_functions.dart' as functions;
import '/index.dart';
import 'package:cloud_firestore/cloud_firestore.dart' hide Type;
import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'sign_up_page_model.dart';
export 'sign_up_page_model.dart';

class SignUpPageWidget extends StatefulWidget {
  const SignUpPageWidget({super.key});

  static String routeName = 'SignUpPage';
  static String routePath = '/signUpPage';

  @override
  State<SignUpPageWidget> createState() => _SignUpPageWidgetState();
}

class _SignUpPageWidgetState extends State<SignUpPageWidget> {
  late SignUpPageModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => SignUpPageModel());

    _model.fullNameFieldTextController ??= TextEditingController();
    _model.fullNameFieldFocusNode ??= FocusNode();

    _model.usernameFieldTextController ??= TextEditingController();
    _model.usernameFieldFocusNode ??= FocusNode();

    _model.emailFieldTextController ??= TextEditingController();
    _model.emailFieldFocusNode ??= FocusNode();

    _model.passwordFieldTextController ??= TextEditingController();
    _model.passwordFieldFocusNode ??= FocusNode();

    _model.confirmPasswordFieldTextController ??= TextEditingController();
    _model.confirmPasswordFieldFocusNode ??= FocusNode();

    _model.activationSwitchValue = false;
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
                colors: [Color(0xFF0A0E29), Color(0xFF070A1F)],
                stops: [0.0, 1.0],
                begin: AlignmentDirectional(0.0, 1.0),
                end: AlignmentDirectional(0, -1.0),
              ),
            ),
            child: Padding(
              padding: EdgeInsetsDirectional.fromSTEB(20.0, 16.0, 20.0, 32.0),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: (FFMainAxisAlignment.start).flutterValue,
                  crossAxisAlignment: (FFCrossAxisAlignment.start).flutterValue,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    InkWell(
                      splashColor: Colors.transparent,
                      focusColor: Colors.transparent,
                      hoverColor: Colors.transparent,
                      highlightColor: Colors.transparent,
                      onTap: () async {
                        context.pop();
                      },
                      child: Row(
                        mainAxisSize: MainAxisSize.max,
                        mainAxisAlignment:
                            (FFMainAxisAlignment.start).flutterValue,
                        crossAxisAlignment:
                            (FFCrossAxisAlignment.center).flutterValue,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Icon(
                            Icons.arrow_back,
                            color: Color(0xFFE5C185),
                            size: 24.0,
                          ),
                        ],
                      ),
                    ),
                    Container(
                      height: 16.0,
                    ),
                    Text(
                      'Create your account',
                      style:
                          FlutterFlowTheme.of(context).headlineSmall.override(
                                font: GoogleFonts.inter(
                                  fontWeight: FlutterFlowTheme.of(context)
                                      .headlineSmall
                                      .fontWeight,
                                  fontStyle: FlutterFlowTheme.of(context)
                                      .headlineSmall
                                      .fontStyle,
                                ),
                                color: Colors.white,
                                letterSpacing: 0.0,
                                fontWeight: FlutterFlowTheme.of(context)
                                    .headlineSmall
                                    .fontWeight,
                                fontStyle: FlutterFlowTheme.of(context)
                                    .headlineSmall
                                    .fontStyle,
                              ),
                    ),
                    Container(
                      height: 6.0,
                    ),
                    Text(
                      'Your sanctuary, your privacy',
                      style: FlutterFlowTheme.of(context).bodyMedium.override(
                            font: GoogleFonts.inter(
                              fontWeight: FlutterFlowTheme.of(context)
                                  .bodyMedium
                                  .fontWeight,
                              fontStyle: FlutterFlowTheme.of(context)
                                  .bodyMedium
                                  .fontStyle,
                            ),
                            color: Color(0xFFA0A5C2),
                            letterSpacing: 0.0,
                            fontWeight: FlutterFlowTheme.of(context)
                                .bodyMedium
                                .fontWeight,
                            fontStyle: FlutterFlowTheme.of(context)
                                .bodyMedium
                                .fontStyle,
                          ),
                    ),
                    Container(
                      height: 28.0,
                    ),
                    TextFormField(
                      controller: _model.fullNameFieldTextController,
                      focusNode: _model.fullNameFieldFocusNode,
                      obscureText: false,
                      decoration: InputDecoration(
                        labelText: 'Full name',
                        labelStyle: TextStyle(
                          color: FlutterFlowTheme.of(context).secondaryText,
                          fontSize: 13.0,
                        ),
                        hintStyle: TextStyle(
                          color: FlutterFlowTheme.of(context).secondaryText,
                          fontSize: 15.0,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderSide: BorderSide(
                            color: Color(0x00000000),
                            width: 1.0,
                          ),
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(4.0),
                            topRight: Radius.circular(4.0),
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderSide: BorderSide(
                            color: Color(0x00000000),
                            width: 1.0,
                          ),
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(4.0),
                            topRight: Radius.circular(4.0),
                          ),
                        ),
                        errorBorder: OutlineInputBorder(
                          borderSide: BorderSide(
                            color: Color(0x00000000),
                            width: 1.0,
                          ),
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(4.0),
                            topRight: Radius.circular(4.0),
                          ),
                        ),
                        focusedErrorBorder: OutlineInputBorder(
                          borderSide: BorderSide(
                            color: Color(0x00000000),
                            width: 1.0,
                          ),
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(4.0),
                            topRight: Radius.circular(4.0),
                          ),
                        ),
                        filled: true,
                        fillColor: FlutterFlowTheme.of(context).tertiary,
                        contentPadding: EdgeInsets.all(18.0),
                        prefixIcon: Icon(
                          Icons.person_outline,
                        ),
                      ),
                      style: TextStyle(
                        color: FlutterFlowTheme.of(context).primaryText,
                        fontSize: 15.0,
                      ),
                      maxLines: null,
                      cursorColor: FlutterFlowTheme.of(context).primary,
                      validator: _model.fullNameFieldTextControllerValidator
                          .asValidator(context),
                    ),
                    Container(
                      height: 14.0,
                    ),
                    TextFormField(
                      controller: _model.usernameFieldTextController,
                      focusNode: _model.usernameFieldFocusNode,
                      obscureText: false,
                      decoration: InputDecoration(
                        labelText: '@username',
                        labelStyle: TextStyle(
                          color: FlutterFlowTheme.of(context).secondaryText,
                          fontSize: 13.0,
                        ),
                        hintStyle: TextStyle(
                          color: FlutterFlowTheme.of(context).secondaryText,
                          fontSize: 15.0,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderSide: BorderSide(
                            color: Color(0x00000000),
                            width: 1.0,
                          ),
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(4.0),
                            topRight: Radius.circular(4.0),
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderSide: BorderSide(
                            color: Color(0x00000000),
                            width: 1.0,
                          ),
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(4.0),
                            topRight: Radius.circular(4.0),
                          ),
                        ),
                        errorBorder: OutlineInputBorder(
                          borderSide: BorderSide(
                            color: Color(0x00000000),
                            width: 1.0,
                          ),
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(4.0),
                            topRight: Radius.circular(4.0),
                          ),
                        ),
                        focusedErrorBorder: OutlineInputBorder(
                          borderSide: BorderSide(
                            color: Color(0x00000000),
                            width: 1.0,
                          ),
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(4.0),
                            topRight: Radius.circular(4.0),
                          ),
                        ),
                        filled: true,
                        fillColor: FlutterFlowTheme.of(context).tertiary,
                        contentPadding: EdgeInsets.all(18.0),
                        prefixIcon: Icon(
                          Icons.alternate_email,
                        ),
                      ),
                      style: TextStyle(
                        color: FlutterFlowTheme.of(context).primaryText,
                        fontSize: 15.0,
                      ),
                      maxLines: null,
                      cursorColor: FlutterFlowTheme.of(context).primary,
                      validator: _model.usernameFieldTextControllerValidator
                          .asValidator(context),
                    ),
                    Container(
                      height: 8.0,
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.max,
                      mainAxisAlignment:
                          (FFMainAxisAlignment.start).flutterValue,
                      crossAxisAlignment:
                          (FFCrossAxisAlignment.center).flutterValue,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Icon(
                          Icons.shield,
                          color: Color(0xFFE5C185),
                          size: 14.0,
                        ),
                        Expanded(
                          flex: 1,
                          child: Text(
                            'Your public handle. Your real name always stays private.',
                            style:
                                FlutterFlowTheme.of(context).bodySmall.override(
                                      font: GoogleFonts.inter(
                                        fontWeight: FlutterFlowTheme.of(context)
                                            .bodySmall
                                            .fontWeight,
                                        fontStyle: FlutterFlowTheme.of(context)
                                            .bodySmall
                                            .fontStyle,
                                      ),
                                      color: Color(0xFFA0A5C2),
                                      letterSpacing: 0.0,
                                      fontWeight: FlutterFlowTheme.of(context)
                                          .bodySmall
                                          .fontWeight,
                                      fontStyle: FlutterFlowTheme.of(context)
                                          .bodySmall
                                          .fontStyle,
                                    ),
                          ),
                        ),
                      ].divide(SizedBox(width: 6.0)),
                    ),
                    Container(
                      height: 14.0,
                    ),
                    TextFormField(
                      controller: _model.emailFieldTextController,
                      focusNode: _model.emailFieldFocusNode,
                      obscureText: false,
                      decoration: InputDecoration(
                        labelText: 'Email',
                        labelStyle: TextStyle(
                          color: FlutterFlowTheme.of(context).secondaryText,
                          fontSize: 13.0,
                        ),
                        hintStyle: TextStyle(
                          color: FlutterFlowTheme.of(context).secondaryText,
                          fontSize: 15.0,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderSide: BorderSide(
                            color: Color(0x00000000),
                            width: 1.0,
                          ),
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(4.0),
                            topRight: Radius.circular(4.0),
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderSide: BorderSide(
                            color: Color(0x00000000),
                            width: 1.0,
                          ),
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(4.0),
                            topRight: Radius.circular(4.0),
                          ),
                        ),
                        errorBorder: OutlineInputBorder(
                          borderSide: BorderSide(
                            color: Color(0x00000000),
                            width: 1.0,
                          ),
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(4.0),
                            topRight: Radius.circular(4.0),
                          ),
                        ),
                        focusedErrorBorder: OutlineInputBorder(
                          borderSide: BorderSide(
                            color: Color(0x00000000),
                            width: 1.0,
                          ),
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(4.0),
                            topRight: Radius.circular(4.0),
                          ),
                        ),
                        filled: true,
                        fillColor: FlutterFlowTheme.of(context).tertiary,
                        contentPadding: EdgeInsets.all(18.0),
                        prefixIcon: Icon(
                          Icons.mail_outline,
                        ),
                      ),
                      style: TextStyle(
                        color: FlutterFlowTheme.of(context).primaryText,
                        fontSize: 15.0,
                      ),
                      maxLines: null,
                      cursorColor: FlutterFlowTheme.of(context).primary,
                      validator: _model.emailFieldTextControllerValidator
                          .asValidator(context),
                    ),
                    Container(
                      height: 14.0,
                    ),
                    TextFormField(
                      controller: _model.passwordFieldTextController,
                      focusNode: _model.passwordFieldFocusNode,
                      obscureText: !_model.passwordFieldVisibility,
                      decoration: InputDecoration(
                        labelText: 'Password',
                        labelStyle: TextStyle(
                          color: FlutterFlowTheme.of(context).secondaryText,
                          fontSize: 13.0,
                        ),
                        hintStyle: TextStyle(
                          color: FlutterFlowTheme.of(context).secondaryText,
                          fontSize: 15.0,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderSide: BorderSide(
                            color: Color(0x00000000),
                            width: 1.0,
                          ),
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(4.0),
                            topRight: Radius.circular(4.0),
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderSide: BorderSide(
                            color: Color(0x00000000),
                            width: 1.0,
                          ),
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(4.0),
                            topRight: Radius.circular(4.0),
                          ),
                        ),
                        errorBorder: OutlineInputBorder(
                          borderSide: BorderSide(
                            color: Color(0x00000000),
                            width: 1.0,
                          ),
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(4.0),
                            topRight: Radius.circular(4.0),
                          ),
                        ),
                        focusedErrorBorder: OutlineInputBorder(
                          borderSide: BorderSide(
                            color: Color(0x00000000),
                            width: 1.0,
                          ),
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(4.0),
                            topRight: Radius.circular(4.0),
                          ),
                        ),
                        filled: true,
                        fillColor: FlutterFlowTheme.of(context).tertiary,
                        contentPadding: EdgeInsets.all(18.0),
                        prefixIcon: Icon(
                          Icons.lock_outline,
                        ),
                        suffixIcon: InkWell(
                          onTap: () async {
                            safeSetState(() => _model.passwordFieldVisibility =
                                !_model.passwordFieldVisibility);
                          },
                          focusNode:
                              _model.passwordFieldPasswordVisibilityFocusNode
                                ..skipTraversal = !(false),
                          child: Icon(
                            _model.passwordFieldVisibility
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            size: 22,
                          ),
                        ),
                      ),
                      style: TextStyle(
                        color: FlutterFlowTheme.of(context).primaryText,
                        fontSize: 15.0,
                      ),
                      cursorColor: FlutterFlowTheme.of(context).primary,
                      validator: _model.passwordFieldTextControllerValidator
                          .asValidator(context),
                    ),
                    Container(
                      height: 14.0,
                    ),
                    TextFormField(
                      controller: _model.confirmPasswordFieldTextController,
                      focusNode: _model.confirmPasswordFieldFocusNode,
                      obscureText: !_model.confirmPasswordFieldVisibility,
                      decoration: InputDecoration(
                        labelText: 'Confirm password',
                        labelStyle: TextStyle(
                          color: FlutterFlowTheme.of(context).secondaryText,
                          fontSize: 13.0,
                        ),
                        hintStyle: TextStyle(
                          color: FlutterFlowTheme.of(context).secondaryText,
                          fontSize: 15.0,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderSide: BorderSide(
                            color: Color(0x00000000),
                            width: 1.0,
                          ),
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(4.0),
                            topRight: Radius.circular(4.0),
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderSide: BorderSide(
                            color: Color(0x00000000),
                            width: 1.0,
                          ),
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(4.0),
                            topRight: Radius.circular(4.0),
                          ),
                        ),
                        errorBorder: OutlineInputBorder(
                          borderSide: BorderSide(
                            color: Color(0x00000000),
                            width: 1.0,
                          ),
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(4.0),
                            topRight: Radius.circular(4.0),
                          ),
                        ),
                        focusedErrorBorder: OutlineInputBorder(
                          borderSide: BorderSide(
                            color: Color(0x00000000),
                            width: 1.0,
                          ),
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(4.0),
                            topRight: Radius.circular(4.0),
                          ),
                        ),
                        filled: true,
                        fillColor: FlutterFlowTheme.of(context).tertiary,
                        contentPadding: EdgeInsets.all(18.0),
                        prefixIcon: Icon(
                          Icons.lock_outline,
                        ),
                        suffixIcon: InkWell(
                          onTap: () async {
                            safeSetState(() =>
                                _model.confirmPasswordFieldVisibility =
                                    !_model.confirmPasswordFieldVisibility);
                          },
                          focusNode: _model
                              .confirmPasswordFieldPasswordVisibilityFocusNode
                            ..skipTraversal = !(false),
                          child: Icon(
                            _model.confirmPasswordFieldVisibility
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            size: 22,
                          ),
                        ),
                      ),
                      style: TextStyle(
                        color: FlutterFlowTheme.of(context).primaryText,
                        fontSize: 15.0,
                      ),
                      cursorColor: FlutterFlowTheme.of(context).primary,
                      validator: _model
                          .confirmPasswordFieldTextControllerValidator
                          .asValidator(context),
                    ),
                    Container(
                      height: 22.0,
                    ),
                    if (false)
                      Container(
                        decoration: BoxDecoration(
                          color: Color(0xFF12183D),
                          boxShadow: [
                            BoxShadow(
                              blurRadius: 20.0,
                              color: Color(0x40000000),
                              offset: Offset(
                                0.0,
                                8.0,
                              ),
                              spreadRadius: 0.0,
                            )
                          ],
                          borderRadius: BorderRadius.circular(16.0),
                          border: Border.all(
                            color: Color(0x59E5C185),
                            width: 1.0,
                          ),
                        ),
                        child: Padding(
                          padding: EdgeInsets.all(18.0),
                          child: Row(
                            mainAxisSize: MainAxisSize.max,
                            mainAxisAlignment:
                                (FFMainAxisAlignment.start).flutterValue,
                            crossAxisAlignment:
                                (FFCrossAxisAlignment.center).flutterValue,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Container(
                                width: 44.0,
                                height: 44.0,
                                decoration: BoxDecoration(
                                  color: Color(0x1FE5C185),
                                  borderRadius: BorderRadius.circular(14.0),
                                ),
                                alignment: AlignmentDirectional(0.0, 0.0),
                                child: Icon(
                                  Icons.account_balance_wallet,
                                  color: Color(0xFFE5C185),
                                  size: 22.0,
                                ),
                              ),
                              Expanded(
                                flex: 1,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  mainAxisAlignment:
                                      (FFMainAxisAlignment.start).flutterValue,
                                  crossAxisAlignment:
                                      (FFCrossAxisAlignment.start).flutterValue,
                                  textBaseline: TextBaseline.alphabetic,
                                  children: [
                                    Text(
                                      'Financial Activation',
                                      style: FlutterFlowTheme.of(context)
                                          .titleSmall
                                          .override(
                                            font: GoogleFonts.inter(
                                              fontWeight:
                                                  FlutterFlowTheme.of(context)
                                                      .titleSmall
                                                      .fontWeight,
                                              fontStyle:
                                                  FlutterFlowTheme.of(context)
                                                      .titleSmall
                                                      .fontStyle,
                                            ),
                                            color: Colors.white,
                                            letterSpacing: 0.0,
                                            fontWeight:
                                                FlutterFlowTheme.of(context)
                                                    .titleSmall
                                                    .fontWeight,
                                            fontStyle:
                                                FlutterFlowTheme.of(context)
                                                    .titleSmall
                                                    .fontStyle,
                                          ),
                                    ),
                                    Text(
                                      'Turn on to access protection and savings tools',
                                      style: FlutterFlowTheme.of(context)
                                          .bodySmall
                                          .override(
                                            font: GoogleFonts.inter(
                                              fontWeight:
                                                  FlutterFlowTheme.of(context)
                                                      .bodySmall
                                                      .fontWeight,
                                              fontStyle:
                                                  FlutterFlowTheme.of(context)
                                                      .bodySmall
                                                      .fontStyle,
                                            ),
                                            color: Color(0xFFA0A5C2),
                                            letterSpacing: 0.0,
                                            fontWeight:
                                                FlutterFlowTheme.of(context)
                                                    .bodySmall
                                                    .fontWeight,
                                            fontStyle:
                                                FlutterFlowTheme.of(context)
                                                    .bodySmall
                                                    .fontStyle,
                                          ),
                                    ),
                                  ].divide(SizedBox(height: 2.0)),
                                ),
                              ),
                              Switch(
                                value: _model.activationSwitchValue!,
                                onChanged: (newValue) async {
                                  safeSetState(() =>
                                      _model.activationSwitchValue = newValue!);
                                },
                                activeColor: Colors.white,
                                activeTrackColor:
                                    FlutterFlowTheme.of(context).primary,
                                inactiveTrackColor:
                                    FlutterFlowTheme.of(context).tertiary,
                                inactiveThumbColor:
                                    FlutterFlowTheme.of(context).secondaryText,
                              ),
                            ].divide(SizedBox(width: 14.0)),
                          ),
                        ),
                      ),
                    Container(
                      height: 16.0,
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.max,
                      mainAxisAlignment:
                          (FFMainAxisAlignment.start).flutterValue,
                      crossAxisAlignment:
                          (FFCrossAxisAlignment.center).flutterValue,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Theme(
                          data: ThemeData(
                            checkboxTheme: CheckboxThemeData(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(4.0),
                              ),
                            ),
                            unselectedWidgetColor:
                                FlutterFlowTheme.of(context).secondaryText,
                          ),
                          child: Checkbox(
                            value: _model.termsCheckValue ??= false,
                            onChanged: (newValue) async {
                              safeSetState(
                                  () => _model.termsCheckValue = newValue!);
                            },
                            side: (FlutterFlowTheme.of(context).secondaryText !=
                                    null)
                                ? BorderSide(
                                    width: 2,
                                    color: FlutterFlowTheme.of(context)
                                        .secondaryText!,
                                  )
                                : null,
                            activeColor: FlutterFlowTheme.of(context).primary,
                            checkColor: Color(0xFF0A0E29),
                          ),
                        ),
                        Expanded(
                          flex: 1,
                          child: Text(
                            'I agree to the Terms of Service and Privacy Policy',
                            style:
                                FlutterFlowTheme.of(context).bodySmall.override(
                                      font: GoogleFonts.inter(
                                        fontWeight: FlutterFlowTheme.of(context)
                                            .bodySmall
                                            .fontWeight,
                                        fontStyle: FlutterFlowTheme.of(context)
                                            .bodySmall
                                            .fontStyle,
                                      ),
                                      color: Color(0xFFA0A5C2),
                                      letterSpacing: 0.0,
                                      fontWeight: FlutterFlowTheme.of(context)
                                          .bodySmall
                                          .fontWeight,
                                      fontStyle: FlutterFlowTheme.of(context)
                                          .bodySmall
                                          .fontStyle,
                                    ),
                          ),
                        ),
                      ].divide(SizedBox(width: 10.0)),
                    ),
                    Container(
                      height: 24.0,
                    ),
                    InkWell(
                      splashColor: Colors.transparent,
                      focusColor: Colors.transparent,
                      hoverColor: Colors.transparent,
                      highlightColor: Colors.transparent,
                      onTap: () async {
                        var _shouldSetState = false;
                        if (!_model.termsCheckValue!) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Please accept the Terms of Service and Privacy Policy',
                                style: TextStyle(),
                              ),
                              duration: Duration(milliseconds: 4000),
                            ),
                          );
                          if (_shouldSetState) safeSetState(() {});
                          return;
                        }
                        if (_model.fullNameFieldTextController.text == null ||
                            _model.fullNameFieldTextController.text == '') {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Please fill in all fields',
                                style: TextStyle(),
                              ),
                              duration: Duration(milliseconds: 4000),
                            ),
                          );
                          if (_shouldSetState) safeSetState(() {});
                          return;
                        }
                        if (_model.usernameFieldTextController.text == null ||
                            _model.usernameFieldTextController.text == '') {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Please fill in all fields',
                                style: TextStyle(),
                              ),
                              duration: Duration(milliseconds: 4000),
                            ),
                          );
                          if (_shouldSetState) safeSetState(() {});
                          return;
                        }
                        if (_model.emailFieldTextController.text == null ||
                            _model.emailFieldTextController.text == '') {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Please fill in all fields',
                                style: TextStyle(),
                              ),
                              duration: Duration(milliseconds: 4000),
                            ),
                          );
                          if (_shouldSetState) safeSetState(() {});
                          return;
                        }
                        if (_model.passwordFieldTextController.text == null ||
                            _model.passwordFieldTextController.text == '') {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Please fill in all fields',
                                style: TextStyle(),
                              ),
                              duration: Duration(milliseconds: 4000),
                            ),
                          );
                          if (_shouldSetState) safeSetState(() {});
                          return;
                        }
                        if (_model.confirmPasswordFieldTextController.text ==
                                null ||
                            _model.confirmPasswordFieldTextController.text ==
                                '') {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Please fill in all fields',
                                style: TextStyle(),
                              ),
                              duration: Duration(milliseconds: 4000),
                            ),
                          );
                          if (_shouldSetState) safeSetState(() {});
                          return;
                        }
                        if (!(_model.passwordFieldTextController.text ==
                            _model.confirmPasswordFieldTextController.text)) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Passwords do not match',
                                style: TextStyle(),
                              ),
                              duration: Duration(milliseconds: 4000),
                            ),
                          );
                          if (_shouldSetState) safeSetState(() {});
                          return;
                        }
                        GoRouter.of(context).prepareAuthEvent();
                        if (_model.passwordFieldTextController.text !=
                            _model.confirmPasswordFieldTextController.text) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Passwords don\'t match!',
                              ),
                            ),
                          );
                          return;
                        }

                        final user = await authManager.createAccountWithEmail(
                          context,
                          _model.emailFieldTextController.text,
                          _model.passwordFieldTextController.text,
                        );
                        if (user == null) {
                          return;
                        }

                        _model.taken = await queryUsernamesRecordOnce(
                          queryBuilder: (usernamesRecord) =>
                              usernamesRecord.where(
                            'handle',
                            isEqualTo: functions.cleanHandle(
                                _model.usernameFieldTextController.text),
                          ),
                          limit: 1,
                        );
                        _shouldSetState = true;
                        if (!(_model.taken?.length == 0)) {
                          await authManager.deleteUser(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'That @username is already taken. Please choose another.',
                                style: TextStyle(),
                              ),
                              duration: Duration(milliseconds: 4000),
                            ),
                          );
                          if (_shouldSetState) safeSetState(() {});
                          return;
                        }

                        await currentUserReference!
                            .update(createUsersRecordData(
                          userId: currentUserUid,
                          userHandle:
                              '@${functions.cleanHandle(_model.usernameFieldTextController.text)}',
                          displayName: _model.fullNameFieldTextController.text,
                          profileImageUrl: '',
                          createdAt: getCurrentTimestamp,
                          financialActivationEnabled: false,
                        ));

                        var usernamesRecordReference =
                            UsernamesRecord.collection.doc();
                        await usernamesRecordReference
                            .set(createUsernamesRecordData(
                          handle: functions.cleanHandle(
                              _model.usernameFieldTextController.text),
                          uid: currentUserUid,
                          createdTime: getCurrentTimestamp,
                        ));
                        _model.document = UsernamesRecord.getDocumentFromData(
                            createUsernamesRecordData(
                              handle: functions.cleanHandle(
                                  _model.usernameFieldTextController.text),
                              uid: currentUserUid,
                              createdTime: getCurrentTimestamp,
                            ),
                            usernamesRecordReference);
                        _shouldSetState = true;

                        var publicProfilesRecordReference =
                            PublicProfilesRecord.collection.doc();
                        await publicProfilesRecordReference
                            .set(createPublicProfilesRecordData(
                          uid: currentUserUid,
                          handle:
                              '@${functions.cleanHandle(_model.usernameFieldTextController.text)}',
                          memberSince: getCurrentTimestamp,
                        ));
                        _model.document2 =
                            PublicProfilesRecord.getDocumentFromData(
                                createPublicProfilesRecordData(
                                  uid: currentUserUid,
                                  handle:
                                      '@${functions.cleanHandle(_model.usernameFieldTextController.text)}',
                                  memberSince: getCurrentTimestamp,
                                ),
                                publicProfilesRecordReference);
                        _shouldSetState = true;
                        FFAppState().financialActivation = false;
                        safeSetState(() {});

                        context.goNamedAuth(
                            DashboardPageWidget.routeName, context.mounted);

                        if (_shouldSetState) safeSetState(() {});
                      },
                      child: Container(
                        child: Container(
                          width: double.infinity,
                          height: 54.0,
                          decoration: BoxDecoration(
                            color: FlutterFlowTheme.of(context).primary,
                            borderRadius: BorderRadius.circular(16.0),
                          ),
                          alignment: AlignmentDirectional(0.0, 0.0),
                          child: Text(
                            'Create Account',
                            style: FlutterFlowTheme.of(context)
                                .titleSmall
                                .override(
                                  font: GoogleFonts.inter(
                                    fontWeight: FlutterFlowTheme.of(context)
                                        .titleSmall
                                        .fontWeight,
                                    fontStyle: FlutterFlowTheme.of(context)
                                        .titleSmall
                                        .fontStyle,
                                  ),
                                  color: Color(0xFF0A0E29),
                                  letterSpacing: 0.0,
                                  fontWeight: FlutterFlowTheme.of(context)
                                      .titleSmall
                                      .fontWeight,
                                  fontStyle: FlutterFlowTheme.of(context)
                                      .titleSmall
                                      .fontStyle,
                                ),
                          ),
                        ),
                      ),
                    ),
                    Container(
                      height: 18.0,
                    ),
                    InkWell(
                      splashColor: Colors.transparent,
                      focusColor: Colors.transparent,
                      hoverColor: Colors.transparent,
                      highlightColor: Colors.transparent,
                      onTap: () async {
                        context.pushNamed(LoginPageWidget.routeName);
                      },
                      child: Row(
                        mainAxisSize: MainAxisSize.max,
                        mainAxisAlignment:
                            (FFMainAxisAlignment.center).flutterValue,
                        crossAxisAlignment:
                            (FFCrossAxisAlignment.center).flutterValue,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            'Already have an account? ',
                            style: FlutterFlowTheme.of(context)
                                .bodyMedium
                                .override(
                                  font: GoogleFonts.inter(
                                    fontWeight: FlutterFlowTheme.of(context)
                                        .bodyMedium
                                        .fontWeight,
                                    fontStyle: FlutterFlowTheme.of(context)
                                        .bodyMedium
                                        .fontStyle,
                                  ),
                                  color: Color(0xFFA0A5C2),
                                  letterSpacing: 0.0,
                                  fontWeight: FlutterFlowTheme.of(context)
                                      .bodyMedium
                                      .fontWeight,
                                  fontStyle: FlutterFlowTheme.of(context)
                                      .bodyMedium
                                      .fontStyle,
                                ),
                          ),
                          Text(
                            'Sign in',
                            style: FlutterFlowTheme.of(context)
                                .titleSmall
                                .override(
                                  font: GoogleFonts.inter(
                                    fontWeight: FlutterFlowTheme.of(context)
                                        .titleSmall
                                        .fontWeight,
                                    fontStyle: FlutterFlowTheme.of(context)
                                        .titleSmall
                                        .fontStyle,
                                  ),
                                  color: Color(0xFFE5C185),
                                  letterSpacing: 0.0,
                                  fontWeight: FlutterFlowTheme.of(context)
                                      .titleSmall
                                      .fontWeight,
                                  fontStyle: FlutterFlowTheme.of(context)
                                      .titleSmall
                                      .fontStyle,
                                ),
                          ),
                        ],
                      ),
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
