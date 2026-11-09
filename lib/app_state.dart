import 'package:flutter/material.dart'
    show ChangeNotifier, Color, Colors, VoidCallback;
import '/backend/backend.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'flutter_flow/flutter_flow_util.dart';

class FFAppState extends ChangeNotifier {
  static FFAppState _instance = FFAppState._internal();

  factory FFAppState() {
    return _instance;
  }

  FFAppState._internal();

  static void reset() {
    _instance = FFAppState._internal();
  }

  Future initializePersistedState() async {
    prefs = await SharedPreferences.getInstance();
    _safeInit(() {
      _financialActivation =
          prefs.getBool('ff_financialActivation') ?? _financialActivation;
    });
    _safeInit(() {
      _displayHandle = prefs.getString('ff_displayHandle') ?? _displayHandle;
    });
  }

  void update(VoidCallback callback) {
    callback();
    notifyListeners();
  }

  late SharedPreferences prefs;

  /// DSL app state financialActivation
  bool _financialActivation = false;
  bool get financialActivation => _financialActivation;
  set financialActivation(bool value) {
    _financialActivation = value;
    prefs.setBool('ff_financialActivation', value);
  }

  /// DSL app state displayHandle
  String _displayHandle = '@username';
  String get displayHandle => _displayHandle;
  set displayHandle(String value) {
    _displayHandle = value;
    prefs.setString('ff_displayHandle', value);
  }
}

void _safeInit(Function() initializeField) {
  try {
    initializeField();
  } catch (_) {}
}

Future _safeInitAsync(Function() initializeField) async {
  try {
    await initializeField();
  } catch (_) {}
}
