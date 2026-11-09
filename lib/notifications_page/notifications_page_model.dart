import '/components/section_header_widget.dart';
import '/flutter_flow/ff_builtin_enums.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import 'dart:ui';
import 'notifications_page_widget.dart' show NotificationsPageWidget;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

class NotificationsPageModel extends FlutterFlowModel<NotificationsPageWidget> {
  ///  Local state fields for this page.

  bool? liveReminders = true;

  bool? dailyReflection = true;

  bool? savingsUpdates = false;

  bool? communityActivity = true;

  ///  State fields for stateful widgets in this page.

  // State field(s) for liveRemindersSwitch widget.
  bool? liveRemindersSwitchValue;
  // State field(s) for dailyReflectionSwitch widget.
  bool? dailyReflectionSwitchValue;
  // State field(s) for savingsUpdatesSwitch widget.
  bool? savingsUpdatesSwitchValue;
  // State field(s) for communityActivitySwitch widget.
  bool? communityActivitySwitchValue;
  // Model for SectionHeader.
  late SectionHeaderModel sectionHeaderModel;

  @override
  void initState(BuildContext context) {
    sectionHeaderModel = createModel(context, () => SectionHeaderModel());
  }

  @override
  void dispose() {
    sectionHeaderModel.dispose();
  }
}
