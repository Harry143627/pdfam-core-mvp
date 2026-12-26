import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:page_transition/page_transition.dart';
import 'package:provider/provider.dart';
import '/backend/backend.dart';

import '/auth/base_auth_user_provider.dart';

import '/main.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/lat_lng.dart';
import '/flutter_flow/place.dart';
import '/flutter_flow/flutter_flow_util.dart';
import 'serialization_util.dart';

import '/index.dart';

export 'package:go_router/go_router.dart';
export 'serialization_util.dart';

const kTransitionInfoKey = '__transition_info__';

GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

class AppStateNotifier extends ChangeNotifier {
  AppStateNotifier._();

  static AppStateNotifier? _instance;
  static AppStateNotifier get instance => _instance ??= AppStateNotifier._();

  BaseAuthUser? initialUser;
  BaseAuthUser? user;
  bool showSplashImage = true;
  String? _redirectLocation;

  /// Determines whether the app will refresh and build again when a sign
  /// in or sign out happens. This is useful when the app is launched or
  /// on an unexpected logout. However, this must be turned off when we
  /// intend to sign in/out and then navigate or perform any actions after.
  /// Otherwise, this will trigger a refresh and interrupt the action(s).
  bool notifyOnAuthChange = true;

  bool get loading => user == null || showSplashImage;
  bool get loggedIn => user?.loggedIn ?? false;
  bool get initiallyLoggedIn => initialUser?.loggedIn ?? false;
  bool get shouldRedirect => loggedIn && _redirectLocation != null;

  String getRedirectLocation() => _redirectLocation!;
  bool hasRedirect() => _redirectLocation != null;
  void setRedirectLocationIfUnset(String loc) => _redirectLocation ??= loc;
  void clearRedirectLocation() => _redirectLocation = null;

  /// Mark as not needing to notify on a sign in / out when we intend
  /// to perform subsequent actions (such as navigation) afterwards.
  void updateNotifyOnAuthChange(bool notify) => notifyOnAuthChange = notify;

  void update(BaseAuthUser newUser) {
    final shouldUpdate =
        user?.uid == null || newUser.uid == null || user?.uid != newUser.uid;
    initialUser ??= newUser;
    user = newUser;
    // Refresh the app on auth change unless explicitly marked otherwise.
    // No need to update unless the user has changed.
    if (notifyOnAuthChange && shouldUpdate) {
      notifyListeners();
    }
    // Once again mark the notifier as needing to update on auth change
    // (in order to catch sign in / out events).
    updateNotifyOnAuthChange(true);
  }

  void stopShowingSplashImage() {
    showSplashImage = false;
    notifyListeners();
  }
}

GoRouter createRouter(AppStateNotifier appStateNotifier) => GoRouter(
      initialLocation: '/',
      debugLogDiagnostics: true,
      refreshListenable: appStateNotifier,
      navigatorKey: appNavigatorKey,
      errorBuilder: (context, state) =>
          appStateNotifier.loggedIn ? NavBarPage() : SplashPageWidget(),
      routes: [
        FFRoute(
          name: '_initialize',
          path: '/',
          builder: (context, _) =>
              appStateNotifier.loggedIn ? NavBarPage() : SplashPageWidget(),
        ),
        FFRoute(
          name: SplashPageWidget.routeName,
          path: SplashPageWidget.routePath,
          builder: (context, params) => SplashPageWidget(),
        ),
        FFRoute(
          name: LoginPageWidget.routeName,
          path: LoginPageWidget.routePath,
          builder: (context, params) => LoginPageWidget(),
        ),
        FFRoute(
          name: SignUpPageWidget.routeName,
          path: SignUpPageWidget.routePath,
          builder: (context, params) => SignUpPageWidget(),
        ),
        FFRoute(
          name: ForgotPasswordPageWidget.routeName,
          path: ForgotPasswordPageWidget.routePath,
          builder: (context, params) => ForgotPasswordPageWidget(),
        ),
        FFRoute(
          name: DashboardPageWidget.routeName,
          path: DashboardPageWidget.routePath,
          builder: (context, params) => params.isEmpty
              ? NavBarPage(initialPage: 'DashboardPage')
              : DashboardPageWidget(),
        ),
        FFRoute(
          name: VaultPageWidget.routeName,
          path: VaultPageWidget.routePath,
          builder: (context, params) => params.isEmpty
              ? NavBarPage(initialPage: 'VaultPage')
              : VaultPageWidget(),
        ),
        FFRoute(
          name: ProtectionHubPageWidget.routeName,
          path: ProtectionHubPageWidget.routePath,
          builder: (context, params) => params.isEmpty
              ? NavBarPage(initialPage: 'ProtectionHubPage')
              : ProtectionHubPageWidget(),
        ),
        FFRoute(
          name: LiveSanctuaryPageWidget.routeName,
          path: LiveSanctuaryPageWidget.routePath,
          builder: (context, params) => params.isEmpty
              ? NavBarPage(initialPage: 'LiveSanctuaryPage')
              : LiveSanctuaryPageWidget(),
        ),
        FFRoute(
          name: SoundscapeMixerPageWidget.routeName,
          path: SoundscapeMixerPageWidget.routePath,
          builder: (context, params) => params.isEmpty
              ? NavBarPage(initialPage: 'SoundscapeMixerPage')
              : SoundscapeMixerPageWidget(),
        ),
        FFRoute(
          name: InsuranceMarketplacePageWidget.routeName,
          path: InsuranceMarketplacePageWidget.routePath,
          builder: (context, params) => InsuranceMarketplacePageWidget(),
        ),
        FFRoute(
          name: PowerOfAttorneyPageWidget.routeName,
          path: PowerOfAttorneyPageWidget.routePath,
          builder: (context, params) => PowerOfAttorneyPageWidget(),
        ),
        FFRoute(
          name: MicroSavingsLedgerPageWidget.routeName,
          path: MicroSavingsLedgerPageWidget.routePath,
          builder: (context, params) => MicroSavingsLedgerPageWidget(),
        ),
        FFRoute(
          name: MutualAidLedgerPageWidget.routeName,
          path: MutualAidLedgerPageWidget.routePath,
          builder: (context, params) => MutualAidLedgerPageWidget(),
        ),
        FFRoute(
          name: EmergencyInterventionPageWidget.routeName,
          path: EmergencyInterventionPageWidget.routePath,
          builder: (context, params) => EmergencyInterventionPageWidget(),
        ),
        FFRoute(
          name: CrowdfundingPageWidget.routeName,
          path: CrowdfundingPageWidget.routePath,
          builder: (context, params) => CrowdfundingPageWidget(),
        ),
        FFRoute(
          name: SecurePaymentPageWidget.routeName,
          path: SecurePaymentPageWidget.routePath,
          builder: (context, params) => SecurePaymentPageWidget(),
        ),
        FFRoute(
          name: PreNeedSetupPageWidget.routeName,
          path: PreNeedSetupPageWidget.routePath,
          builder: (context, params) => PreNeedSetupPageWidget(),
        ),
        FFRoute(
          name: PostNeedOnboardingPageWidget.routeName,
          path: PostNeedOnboardingPageWidget.routePath,
          builder: (context, params) => PostNeedOnboardingPageWidget(),
        ),
        FFRoute(
          name: ProfilePageWidget.routeName,
          path: ProfilePageWidget.routePath,
          builder: (context, params) => ProfilePageWidget(),
        ),
        FFRoute(
          name: TermsPageWidget.routeName,
          path: TermsPageWidget.routePath,
          builder: (context, params) => TermsPageWidget(),
        ),
        FFRoute(
          name: PrivacyPolicyPageWidget.routeName,
          path: PrivacyPolicyPageWidget.routePath,
          builder: (context, params) => PrivacyPolicyPageWidget(),
        ),
        FFRoute(
          name: EditProfilePageWidget.routeName,
          path: EditProfilePageWidget.routePath,
          builder: (context, params) => EditProfilePageWidget(),
        ),
        FFRoute(
          name: PrivacySecurityPageWidget.routeName,
          path: PrivacySecurityPageWidget.routePath,
          builder: (context, params) => PrivacySecurityPageWidget(),
        ),
        FFRoute(
          name: NotificationsPageWidget.routeName,
          path: NotificationsPageWidget.routePath,
          builder: (context, params) => NotificationsPageWidget(),
        ),
        FFRoute(
          name: HelpCenterPageWidget.routeName,
          path: HelpCenterPageWidget.routePath,
          builder: (context, params) => HelpCenterPageWidget(),
        ),
        FFRoute(
          name: AboutPageWidget.routeName,
          path: AboutPageWidget.routePath,
          builder: (context, params) => AboutPageWidget(),
        ),
        FFRoute(
          name: VaultCollectionPageWidget.routeName,
          path: VaultCollectionPageWidget.routePath,
          builder: (context, params) => VaultCollectionPageWidget(
            collectionName: params.getParam(
              'collectionName',
              ParamType.String,
            ),
          ),
        ),
        FFRoute(
          name: PlanDetailsPageWidget.routeName,
          path: PlanDetailsPageWidget.routePath,
          builder: (context, params) => PlanDetailsPageWidget(
            planName: params.getParam(
              'planName',
              ParamType.String,
            ),
            planPrice: params.getParam(
              'planPrice',
              ParamType.String,
            ),
          ),
        ),
        FFRoute(
          name: AddSavingsPageWidget.routeName,
          path: AddSavingsPageWidget.routePath,
          builder: (context, params) => AddSavingsPageWidget(),
        ),
        FFRoute(
          name: SetGoalPageWidget.routeName,
          path: SetGoalPageWidget.routePath,
          builder: (context, params) => SetGoalPageWidget(),
        ),
        FFRoute(
          name: PaymentSuccessPageWidget.routeName,
          path: PaymentSuccessPageWidget.routePath,
          builder: (context, params) => PaymentSuccessPageWidget(),
        ),
        FFRoute(
          name: ResetMePageWidget.routeName,
          path: ResetMePageWidget.routePath,
          builder: (context, params) => ResetMePageWidget(),
        ),
        FFRoute(
          name: LoveTokenReceiptPageWidget.routeName,
          path: LoveTokenReceiptPageWidget.routePath,
          asyncParams: {
            'token': getDoc(['loveTokens'], LoveTokensRecord.fromSnapshot),
          },
          builder: (context, params) => LoveTokenReceiptPageWidget(
            token: params.getParam(
              'token',
              ParamType.Document,
            ),
          ),
        ),
        FFRoute(
          name: SendLoveTokenPageWidget.routeName,
          path: SendLoveTokenPageWidget.routePath,
          builder: (context, params) => SendLoveTokenPageWidget(
            preselected: params.getParam(
              'preselected',
              ParamType.bool,
            ),
            preUid: params.getParam(
              'preUid',
              ParamType.String,
            ),
            preHandle: params.getParam(
              'preHandle',
              ParamType.String,
            ),
            preAvatar: params.getParam(
              'preAvatar',
              ParamType.String,
            ),
            preVerified: params.getParam(
              'preVerified',
              ParamType.bool,
            ),
          ),
        ),
        FFRoute(
          name: PartnerDirectoryPageWidget.routeName,
          path: PartnerDirectoryPageWidget.routePath,
          builder: (context, params) => PartnerDirectoryPageWidget(),
        ),
        FFRoute(
          name: CrisisRequestDetailPageWidget.routeName,
          path: CrisisRequestDetailPageWidget.routePath,
          asyncParams: {
            'request':
                getDoc(['crisisRequests'], CrisisRequestsRecord.fromSnapshot),
          },
          builder: (context, params) => CrisisRequestDetailPageWidget(
            request: params.getParam(
              'request',
              ParamType.Document,
            ),
          ),
        ),
        FFRoute(
          name: MyCrisisRequestsPageWidget.routeName,
          path: MyCrisisRequestsPageWidget.routePath,
          builder: (context, params) => MyCrisisRequestsPageWidget(),
        ),
        FFRoute(
          name: CrisisRequestPageWidget.routeName,
          path: CrisisRequestPageWidget.routePath,
          builder: (context, params) => CrisisRequestPageWidget(),
        ),
        FFRoute(
          name: CrisisAdminDetailPageWidget.routeName,
          path: CrisisAdminDetailPageWidget.routePath,
          asyncParams: {
            'request':
                getDoc(['crisisRequests'], CrisisRequestsRecord.fromSnapshot),
          },
          builder: (context, params) => CrisisAdminDetailPageWidget(
            request: params.getParam(
              'request',
              ParamType.Document,
            ),
          ),
        ),
        FFRoute(
          name: CrisisAdminPageWidget.routeName,
          path: CrisisAdminPageWidget.routePath,
          builder: (context, params) => CrisisAdminPageWidget(),
        ),
        FFRoute(
          name: GoLivePageWidget.routeName,
          path: GoLivePageWidget.routePath,
          builder: (context, params) => GoLivePageWidget(),
        ),
        FFRoute(
          name: LiveRoomPageWidget.routeName,
          path: LiveRoomPageWidget.routePath,
          builder: (context, params) => LiveRoomPageWidget(
            sessionId: params.getParam(
              'sessionId',
              ParamType.String,
            ),
            channelName: params.getParam(
              'channelName',
              ParamType.String,
            ),
            appId: params.getParam(
              'appId',
              ParamType.String,
            ),
            token: params.getParam(
              'token',
              ParamType.String,
            ),
            agoraUid: params.getParam(
              'agoraUid',
              ParamType.int,
            ),
            role: params.getParam(
              'role',
              ParamType.String,
            ),
            mode: params.getParam(
              'mode',
              ParamType.String,
            ),
          ),
        ),
        FFRoute(
          name: ApplyToHostPageWidget.routeName,
          path: ApplyToHostPageWidget.routePath,
          builder: (context, params) => ApplyToHostPageWidget(),
        ),
        FFRoute(
          name: HostApplicationsAdminPageWidget.routeName,
          path: HostApplicationsAdminPageWidget.routePath,
          builder: (context, params) => HostApplicationsAdminPageWidget(),
        ),
        FFRoute(
          name: RoundUpPageWidget.routeName,
          path: RoundUpPageWidget.routePath,
          builder: (context, params) => RoundUpPageWidget(),
        ),
        FFRoute(
          name: PublicProfilePageWidget.routeName,
          path: PublicProfilePageWidget.routePath,
          builder: (context, params) => PublicProfilePageWidget(
            targetUid: params.getParam(
              'targetUid',
              ParamType.String,
            ),
            targetHandle: params.getParam(
              'targetHandle',
              ParamType.String,
            ),
          ),
        ),
        FFRoute(
          name: FollowsPageWidget.routeName,
          path: FollowsPageWidget.routePath,
          builder: (context, params) => FollowsPageWidget(),
        ),
        FFRoute(
          name: AdminTierPageWidget.routeName,
          path: AdminTierPageWidget.routePath,
          builder: (context, params) => AdminTierPageWidget(),
        ),
        FFRoute(
          name: ProfileStudioPageWidget.routeName,
          path: ProfileStudioPageWidget.routePath,
          builder: (context, params) => ProfileStudioPageWidget(),
        ),
        FFRoute(
          name: ChooseYourPlanPageWidget.routeName,
          path: ChooseYourPlanPageWidget.routePath,
          builder: (context, params) => ChooseYourPlanPageWidget(),
        ),
        FFRoute(
          name: CheckInPageWidget.routeName,
          path: CheckInPageWidget.routePath,
          builder: (context, params) => CheckInPageWidget(),
        ),
        FFRoute(
          name: PeaceStreakPageWidget.routeName,
          path: PeaceStreakPageWidget.routePath,
          builder: (context, params) => PeaceStreakPageWidget(),
        ),
        FFRoute(
          name: CommunityTopicsPageWidget.routeName,
          path: CommunityTopicsPageWidget.routePath,
          builder: (context, params) => CommunityTopicsPageWidget(
            topic: params.getParam(
              'topic',
              ParamType.String,
            ),
          ),
        ),
        FFRoute(
          name: HowItWorksPageWidget.routeName,
          path: HowItWorksPageWidget.routePath,
          builder: (context, params) => HowItWorksPageWidget(),
        ),
        FFRoute(
          name: LoveWalletPageWidget.routeName,
          path: LoveWalletPageWidget.routePath,
          builder: (context, params) => LoveWalletPageWidget(),
        ),
        FFRoute(
          name: AccountPrivacyPageWidget.routeName,
          path: AccountPrivacyPageWidget.routePath,
          builder: (context, params) => AccountPrivacyPageWidget(),
        )
      ].map((r) => r.toRoute(appStateNotifier)).toList(),
    );

extension NavParamExtensions on Map<String, String?> {
  Map<String, String> get withoutNulls => Map.fromEntries(
        entries
            .where((e) => e.value != null)
            .map((e) => MapEntry(e.key, e.value!)),
      );
}

extension NavigationExtensions on BuildContext {
  void goNamedAuth(
    String name,
    bool mounted, {
    Map<String, String> pathParameters = const <String, String>{},
    Map<String, String> queryParameters = const <String, String>{},
    Object? extra,
    bool ignoreRedirect = false,
  }) =>
      !mounted || GoRouter.of(this).shouldRedirect(ignoreRedirect)
          ? null
          : goNamed(
              name,
              pathParameters: pathParameters,
              queryParameters: queryParameters,
              extra: extra,
            );

  void pushNamedAuth(
    String name,
    bool mounted, {
    Map<String, String> pathParameters = const <String, String>{},
    Map<String, String> queryParameters = const <String, String>{},
    Object? extra,
    bool ignoreRedirect = false,
  }) =>
      !mounted || GoRouter.of(this).shouldRedirect(ignoreRedirect)
          ? null
          : pushNamed(
              name,
              pathParameters: pathParameters,
              queryParameters: queryParameters,
              extra: extra,
            );

  void safePop() {
    // If there is only one route on the stack, navigate to the initial
    // page instead of popping.
    if (canPop()) {
      pop();
    } else {
      go('/');
    }
  }
}

extension GoRouterExtensions on GoRouter {
  AppStateNotifier get appState => AppStateNotifier.instance;
  void prepareAuthEvent([bool ignoreRedirect = false]) =>
      appState.hasRedirect() && !ignoreRedirect
          ? null
          : appState.updateNotifyOnAuthChange(false);
  bool shouldRedirect(bool ignoreRedirect) =>
      !ignoreRedirect && appState.hasRedirect();
  void clearRedirectLocation() => appState.clearRedirectLocation();
  void setRedirectLocationIfUnset(String location) =>
      appState.updateNotifyOnAuthChange(false);
}

extension _GoRouterStateExtensions on GoRouterState {
  Map<String, dynamic> get extraMap =>
      extra != null ? extra as Map<String, dynamic> : {};
  Map<String, dynamic> get allParams => <String, dynamic>{}
    ..addAll(pathParameters)
    ..addAll(uri.queryParameters)
    ..addAll(extraMap);
  TransitionInfo get transitionInfo => extraMap.containsKey(kTransitionInfoKey)
      ? extraMap[kTransitionInfoKey] as TransitionInfo
      : TransitionInfo.appDefault();
}

class FFParameters {
  FFParameters(this.state, [this.asyncParams = const {}]);

  final GoRouterState state;
  final Map<String, Future<dynamic> Function(String)> asyncParams;

  Map<String, dynamic> futureParamValues = {};

  // Parameters are empty if the params map is empty or if the only parameter
  // present is the special extra parameter reserved for the transition info.
  bool get isEmpty =>
      state.allParams.isEmpty ||
      (state.allParams.length == 1 &&
          state.extraMap.containsKey(kTransitionInfoKey));
  bool isAsyncParam(MapEntry<String, dynamic> param) =>
      asyncParams.containsKey(param.key) && param.value is String;
  bool get hasFutures => state.allParams.entries.any(isAsyncParam);
  Future<bool> completeFutures() => Future.wait(
        state.allParams.entries.where(isAsyncParam).map(
          (param) async {
            final doc = await asyncParams[param.key]!(param.value)
                .onError((_, __) => null);
            if (doc != null) {
              futureParamValues[param.key] = doc;
              return true;
            }
            return false;
          },
        ),
      ).onError((_, __) => [false]).then((v) => v.every((e) => e));

  dynamic getParam<T>(
    String paramName,
    ParamType type, {
    bool isList = false,
    List<String>? collectionNamePath,
  }) {
    if (futureParamValues.containsKey(paramName)) {
      return futureParamValues[paramName];
    }
    if (!state.allParams.containsKey(paramName)) {
      return null;
    }
    final param = state.allParams[paramName];
    // Got parameter from `extras`, so just directly return it.
    if (param is! String) {
      return param;
    }
    // Return serialized value.
    return deserializeParam<T>(
      param,
      type,
      isList,
      collectionNamePath: collectionNamePath,
    );
  }
}

class FFRoute {
  const FFRoute({
    required this.name,
    required this.path,
    required this.builder,
    this.requireAuth = false,
    this.asyncParams = const {},
    this.routes = const [],
  });

  final String name;
  final String path;
  final bool requireAuth;
  final Map<String, Future<dynamic> Function(String)> asyncParams;
  final Widget Function(BuildContext, FFParameters) builder;
  final List<GoRoute> routes;

  GoRoute toRoute(AppStateNotifier appStateNotifier) => GoRoute(
        name: name,
        path: path,
        redirect: (context, state) {
          if (appStateNotifier.shouldRedirect) {
            final redirectLocation = appStateNotifier.getRedirectLocation();
            appStateNotifier.clearRedirectLocation();
            return redirectLocation;
          }

          if (requireAuth && !appStateNotifier.loggedIn) {
            appStateNotifier.setRedirectLocationIfUnset(state.uri.toString());
            return '/splashPage';
          }
          return null;
        },
        pageBuilder: (context, state) {
          fixStatusBarOniOS16AndBelow(context);
          final ffParams = FFParameters(state, asyncParams);
          final page = ffParams.hasFutures
              ? FutureBuilder(
                  future: ffParams.completeFutures(),
                  builder: (context, _) => builder(context, ffParams),
                )
              : builder(context, ffParams);
          final child = appStateNotifier.loading
              ? Container(
                  color: Color(0xFF060E1F),
                  child: Center(
                    child: Image.asset(
                      'assets/images/pdfam_logo_login.png',
                      width: MediaQuery.sizeOf(context).width * 0.4,
                      fit: BoxFit.scaleDown,
                    ),
                  ),
                )
              : page;

          final transitionInfo = state.transitionInfo;
          return transitionInfo.hasTransition
              ? CustomTransitionPage(
                  key: state.pageKey,
                  name: state.name,
                  child: child,
                  transitionDuration: transitionInfo.duration,
                  transitionsBuilder:
                      (context, animation, secondaryAnimation, child) =>
                          PageTransition(
                    type: transitionInfo.transitionType,
                    duration: transitionInfo.duration,
                    reverseDuration: transitionInfo.duration,
                    alignment: transitionInfo.alignment,
                    curve: transitionInfo.transitionType ==
                            PageTransitionType.scale
                        ? const Interval(0.0, 0.5)
                        : Curves.linear,
                    child: child,
                  ).buildTransitions(
                    context,
                    animation,
                    secondaryAnimation,
                    child,
                  ),
                )
              : MaterialPage(
                  key: state.pageKey, name: state.name, child: child);
        },
        routes: routes,
      );
}

class TransitionInfo {
  const TransitionInfo({
    required this.hasTransition,
    this.transitionType = PageTransitionType.fade,
    this.duration = const Duration(milliseconds: 300),
    this.alignment,
  });

  final bool hasTransition;
  final PageTransitionType transitionType;
  final Duration duration;
  final Alignment? alignment;

  static TransitionInfo appDefault() => TransitionInfo(hasTransition: false);
}

class RootPageContext {
  const RootPageContext(this.isRootPage, [this.errorRoute]);
  final bool isRootPage;
  final String? errorRoute;

  static bool isInactiveRootPage(BuildContext context) {
    final rootPageContext = context.read<RootPageContext?>();
    final isRootPage = rootPageContext?.isRootPage ?? false;
    final location = GoRouterState.of(context).uri.toString();
    return isRootPage &&
        location != '/' &&
        location != rootPageContext?.errorRoute;
  }

  static Widget wrap(Widget child, {String? errorRoute}) => Provider.value(
        value: RootPageContext(true, errorRoute),
        child: child,
      );
}

extension GoRouterLocationExtension on GoRouter {
  String getCurrentLocation() {
    final RouteMatch lastMatch = routerDelegate.currentConfiguration.last;
    final RouteMatchList matchList = lastMatch is ImperativeRouteMatch
        ? lastMatch.matches
        : routerDelegate.currentConfiguration;
    return matchList.uri.toString();
  }
}
