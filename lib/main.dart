import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'core/widgets/interstitial_ad_manager.dart';
import 'features/auth/bloc/auth_bloc.dart';
import 'package:app_links/app_links.dart';

import 'core/di/injection.dart';
import 'core/services/app_config_service.dart';
import 'core/services/realtime_service.dart';
import 'core/services/live_link_handler.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/services/push_notification_service.dart';
import 'features/auth/bloc/auth_bloc.dart';
import 'features/notifications/bloc/notification_bloc.dart';
import 'features/chat/bloc/chat_bloc.dart';
import 'package:voxa_rtc_engine/voxa.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  unawaited(SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]));

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor:            Colors.transparent,
    statusBarIconBrightness:   Brightness.light,
    systemNavigationBarColor:  Color(0xFF0F0A1A),
  ));

  await configureDependencies();
  // Live config (Agora App ID etc.) — fetched in the BACKGROUND now.
  // Before it was awaited here, so on a slow network the app stayed on the
  // native splash for 10–20 s before anything was drawn. The compile-time
  // fallback is used until the server answers.
  unawaited(
    AppConfigService.init(getIt())
        .timeout(const Duration(seconds: 8), onTimeout: () {})
        .catchError((_) {}),
  );

  // VoxaRTC setup
  VoxaRtc.serverUrl = 'https://gate.voxartc.com';

  // Onek chhoto video tile thakle (seat grid / feed) remote quality
  // tile-er size onujayi adjust hoy, off-screen tile pause hoy.
  // Nijer code-e setRemoteVideoStreamType call korle eta off rakhben.
  VoxaRtc.adaptiveStream = true;

  // Gateway-r sathe connection age thekei khule rakhe, jate prothom
  // join fast hoy. Await kora jabe na, tai startup block hobe na.
  unawaited(VoxaRtc.warmUp());

  runApp(const KingLiveApp());



  // Ads SDK initialize হলেই interstitial আগে থেকে load — startup block করে না
  MobileAds.instance.initialize().then((_) {
    InterstitialAdManager.loadAd();
  });

  Future.delayed(const Duration(seconds: 2), () async {
    try {
      await PushNotificationService.initialize();
    } catch (e) {
      debugPrint('Push notification init failed: \$e');
    }
  });
}

class KingLiveApp extends StatefulWidget {
  const KingLiveApp({super.key});

  @override
  State<KingLiveApp> createState() => _KingLiveAppState();
}

class _KingLiveAppState extends State<KingLiveApp> with WidgetsBindingObserver {
  final _appLinks    = AppLinks();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initDeepLinks();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      try {
        getIt<RealtimeService>().forceReconnect();
      } catch (_) {}
      // Fetch unread count from API to catch messages missed while offline
      try {
        AppRouter.navigatorKey.currentContext
            ?.read<ChatBloc>()
            .add(FetchUnreadCountEvent());
      } catch (_) {}
    }
  }

  void _initDeepLinks() {
    // Live links (https://insafapi.insafelive.com/live/<uuid>) are handled by
    // LiveLinkHandler: it waits for splash + login, validates the link,
    // debounces repeats and leaves the current room before joining.
    try {
      _appLinks.uriLinkStream.listen(
        LiveLinkHandler.instance.handle,
        onError: (_) {},
      );
      _appLinks.getInitialLink().then((uri) {
        if (uri != null) LiveLinkHandler.instance.handle(uri);
      }).catchError((_) {});
    } catch (e) {
      debugPrint('Deep link init failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthBloc>(
          create: (_) => getIt<AuthBloc>()..add(AuthCheckEvent()),
        ),
        BlocProvider<NotificationBloc>(
          create: (_) => getIt<NotificationBloc>()
              ..add(RefreshUnreadCountEvent()),
        ),
        BlocProvider<ChatBloc>(
          create: (_) => getIt<ChatBloc>(),
        ),
      ],
      child: BlocListener<AuthBloc, AuthState>(
          listener: (context, state) {
            if (state is AuthAuthenticated) {
              // A live link that arrived before login opens now.
              LiveLinkHandler.instance.tryOpenPending();
            }
            // Navigate to login on logout
            if (state is AuthUnauthenticated) {
              AppRouter.router.go('/auth');
            }
          },
          child: MaterialApp.router(
        title:                      'Insafe Live',
        debugShowCheckedModeBanner: false,
        theme:                      AppTheme.dark,
        routerConfig:               AppRouter.router,
      ),
        ),
    );
  }
}