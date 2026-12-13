import 'dart:async';

import 'package:display_mode/display_mode.dart';
import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'providers/cloud_backup_provider.dart';
import 'providers/settings_provider.dart';
import 'providers/show_provider.dart';
import 'screens/discover_screen.dart';
import 'screens/home_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/show_detail_screen.dart';
import 'screens/stats_screen.dart';
import 'services/cloud_auto_backup_controller.dart';
import 'services/notification_service.dart';
import 'services/tmdb_service.dart';
import 'theme/app_theme.dart';
import 'widgets/ambient_background.dart';
import 'widgets/expressive_shapes.dart';
import 'widgets/floating_nav_dock.dart';
import 'theme/app_text.dart';
import 'theme/app_shapes.dart';
import 'theme/app_motion.dart';

// ============================================================
// MAIN
// ============================================================

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    debugPrint('FlutterError: ${details.exceptionAsString()}');
  };

  unawaited(_enableHighRefreshRate());

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<ShowProvider>(create: (_) => ShowProvider()),

        ChangeNotifierProvider<SettingsProvider>(
          create: (_) => SettingsProvider(),
        ),

        ChangeNotifierProvider<CloudBackupProvider>(
          create: (_) {
            final provider = CloudBackupProvider();

            unawaited(provider.initialize());

            return provider;
          },
        ),
      ],
      child: const WatcherApp(),
    ),
  );

  unawaited(
    NotificationService.initialize().catchError((e) {
      debugPrint('NotificationService init error: $e');
    }),
  );
}

// ============================================================
// HIGH REFRESH RATE
// ============================================================

Future<void> _enableHighRefreshRate() async {
  try {
    await FlutterDisplayMode.setHighRefreshRate();
  } on PlatformException {
    // Device/API supported না হলে app normal refresh rate এ চলবে।
  } catch (_) {
    // Safety fallback. Refresh rate issue হলেও app startup block হবে না।
  }
}

// ============================================================
// WATCHER APP
// ============================================================

class WatcherApp extends StatelessWidget {
  const WatcherApp({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();

    return DynamicColorBuilder(
      builder: (lightDynamic, darkDynamic) {
        final useDynamic = settings.dynamicColorEnabled;

        return MaterialApp(
          title: 'Watcher',

          debugShowCheckedModeBanner: false,

          theme: AppTheme.light(
            scheme: useDynamic ? lightDynamic : null,
            palette: settings.selectedPalette,
            backdrop: settings.selectedBackdrop,
          ),

          darkTheme: AppTheme.dark(
            scheme: useDynamic ? darkDynamic : null,
            palette: settings.selectedPalette,
            backdrop: settings.selectedBackdrop,
          ),

          themeMode: settings.themeMode,

          home: const MainNavigation(),
        );
      },
    );
  }
}

// ============================================================
// MAIN NAVIGATION
// ============================================================

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation>
    with WidgetsBindingObserver {
  final GlobalKey<HomeScreenState> _homeScreenKey =
      GlobalKey<HomeScreenState>();

  late final PageController _mainPageController;

  late final List<Widget> _screens;

  late final CloudAutoBackupController _cloudAutoBackupController;

  StreamSubscription<void>? _notificationTapSubscription;

  int _index = 0;

  bool _backupOnboardingScheduled = false;

  bool _backupOnboardingOpen = false;

  // ==========================================================
  // INIT
  // ==========================================================

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    _mainPageController = PageController(initialPage: _index);

    _cloudAutoBackupController = CloudAutoBackupController(
      showProvider: context.read<ShowProvider>(),
      cloudProvider: context.read<CloudBackupProvider>(),
    );

    _screens = <Widget>[
      HomeScreen(
        key: _homeScreenKey,
        onOverflowNext: () {
          _onTabTapped(1);
        },
      ),

      DiscoverScreen(
        onOverflowNext: () {
          _onTabTapped(2);
        },
        onOverflowPrev: () {
          _onTabTapped(0);
        },
      ),

      StatsScreen(onCategoryTap: _navigateToCategory),

      const SettingsScreen(),
    ];

    _scheduleDiscoverPrefetch();

    _listenForNotificationTaps();
  }

  // ==========================================================
  // NOTIFICATION TAP -> OPEN SHOW
  // ==========================================================

  void _listenForNotificationTaps() {
    _notificationTapSubscription = NotificationService.onNotificationTap.listen(
      (_) => unawaited(_openPendingNotification()),
    );

    // A tap that launched the app is only known after initialization.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await NotificationService.initialize();

      // Reminders already on but permission revoked? Ask once per start.
      unawaited(NotificationService.ensurePermissionForActiveReminders());

      if (mounted) {
        await _openPendingNotification();
      }
    });
  }

  Future<void> _openPendingNotification() async {
    if (!mounted) {
      return;
    }

    final showId = NotificationService.showIdFromPayload(
      NotificationService.consumePendingPayload(),
    );

    if (showId == null) {
      return;
    }

    final provider = context.read<ShowProvider>();

    // On a cold start the library may still be loading.
    for (var i = 0; i < 50 && provider.loading; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }

    if (!mounted || provider.byId(showId) == null) {
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => ShowDetailScreen(showId: showId)),
    );
  }

  // ==========================================================
  // STARTUP PREFETCH
  // ==========================================================
  //
  // Keep Discover cache warm, but delay it a bit so the first
  // app frames, Google backup init, and Home UI animation do
  // not compete with TMDB network/cache work.
  //
  // ==========================================================

  void _scheduleDiscoverPrefetch() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future<void>.delayed(const Duration(milliseconds: 5000), () {
        if (!mounted) {
          return;
        }

        unawaited(TmdbService.prefetchDiscoverData());
      });
    });
  }

  // ==========================================================
  // BACKUP ONBOARDING
  // ==========================================================

  void _scheduleBackupOnboarding() {
    if (_backupOnboardingScheduled || _backupOnboardingOpen) {
      return;
    }

    final cloud = context.read<CloudBackupProvider>();

    if (!cloud.shouldShowBackupOnboarding) {
      return;
    }

    _backupOnboardingScheduled = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }

      unawaited(_showBackupOnboarding());
    });
  }

  Future<void> _showBackupOnboarding() async {
    if (!mounted || _backupOnboardingOpen) {
      return;
    }

    final cloud = context.read<CloudBackupProvider>();

    if (!cloud.shouldShowBackupOnboarding) {
      return;
    }

    _backupOnboardingOpen = true;

    try {
      await Future<void>.delayed(const Duration(milliseconds: 450));

      if (!mounted || !cloud.shouldShowBackupOnboarding) {
        return;
      }

      await showModalBottomSheet<void>(
        context: context,

        isDismissible: false,

        enableDrag: false,

        isScrollControlled: true,

        backgroundColor: Colors.transparent,

        builder: (sheetContext) {
          return _BackupOnboardingSheet(
            onGoogleConnected: () {
              Navigator.of(sheetContext).pop();
            },
          );
        },
      );
    } finally {
      _backupOnboardingOpen = false;
    }
  }

  // ==========================================================
  // APP LIFECYCLE -> MULTI-DEVICE AUTO SYNC
  // ==========================================================

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _cloudAutoBackupController.onAppResumed();
    }
  }

  // ==========================================================
  // DISPOSE
  // ==========================================================

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);

    unawaited(_notificationTapSubscription?.cancel());

    _cloudAutoBackupController.dispose();

    _mainPageController.dispose();

    super.dispose();
  }

  // ==========================================================
  // TAB TAP
  // ==========================================================

  void _onTabTapped(int index) {
    if (index < 0 || index >= _screens.length) {
      return;
    }

    if (_index == index && index == 0) {
      _homeScreenKey.currentState?.resetToAll();

      return;
    }

    if (_index == index) {
      return;
    }

    setState(() {
      _index = index;
    });

    if (!_mainPageController.hasClients) {
      return;
    }

    _mainPageController.animateToPage(
      index,
      duration: AppMotion.medium,
      curve: Curves.easeOutCubic,
    );
  }

  // ==========================================================
  // PAGE CHANGED
  // ==========================================================

  void _onMainPageChanged(int index) {
    if (_index == index) {
      return;
    }

    setState(() {
      _index = index;
    });
  }

  // ==========================================================
  // STATS -> HOME CATEGORY
  // ==========================================================

  void _navigateToCategory(String category) {
    context.read<ShowProvider>().setCategory(category);

    _homeScreenKey.currentState?.goToCategory(category);

    _onTabTapped(0);
  }

  // ==========================================================
  // BUILD
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Only listen to the onboarding flag.
    // Do not rebuild the whole navigation shell for every
    // cloud backup timestamp/loading/status update.
    final shouldShowBackupOnboarding = context
        .select<CloudBackupProvider, bool>(
          (cloud) => cloud.shouldShowBackupOnboarding,
        );

    if (shouldShowBackupOnboarding) {
      _scheduleBackupOnboarding();
    }

    final overlayStyle = SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarContrastEnforced: false,
      systemNavigationBarIconBrightness: isDark
          ? Brightness.light
          : Brightness.dark,
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyle,

      child: AmbientBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,

          extendBody: true,

          body: PageView(
            controller: _mainPageController,

            // IMPORTANT:
            // Main navigation no longer takes horizontal drag gestures.
            // Home and Discover have their own horizontal category PageViews.
            // Keeping both enabled creates a gesture conflict.
            physics: const NeverScrollableScrollPhysics(),

            allowImplicitScrolling: true,

            onPageChanged: _onMainPageChanged,

            children: _screens,
          ),

          bottomNavigationBar: FloatingNavDock(
            selectedIndex: _index,
            onSelected: _onTabTapped,
            items: const <FloatingNavDockItem>[
              FloatingNavDockItem(
                icon: Icons.movie_creation_outlined,
                selectedIcon: Icons.movie_creation_rounded,
                label: 'Home',
              ),
              FloatingNavDockItem(
                icon: Icons.explore_outlined,
                selectedIcon: Icons.explore_rounded,
                label: 'Discover',
              ),
              FloatingNavDockItem(
                icon: Icons.bar_chart_outlined,
                selectedIcon: Icons.bar_chart_rounded,
                label: 'Stats',
              ),
              FloatingNavDockItem(
                icon: Icons.settings_outlined,
                selectedIcon: Icons.settings_rounded,
                label: 'Settings',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// BACKUP ONBOARDING SHEET
// ============================================================

class _BackupOnboardingSheet extends StatefulWidget {
  final VoidCallback onGoogleConnected;

  const _BackupOnboardingSheet({required this.onGoogleConnected});

  @override
  State<_BackupOnboardingSheet> createState() => _BackupOnboardingSheetState();
}

class _BackupOnboardingSheetState extends State<_BackupOnboardingSheet> {
  bool _connecting = false;

  String? _error;

  // ==========================================================
  // CONNECT GOOGLE
  // ==========================================================

  Future<void> _continueWithGoogle() async {
    if (_connecting) {
      return;
    }

    setState(() {
      _connecting = true;

      _error = null;
    });

    final cloud = context.read<CloudBackupProvider>();

    try {
      final connected = await cloud.connectGoogle();

      if (!mounted) {
        return;
      }

      if (!connected) {
        setState(() {
          _error = cloud.lastError ?? 'Could not connect your Google account.';
        });

        return;
      }

      widget.onGoogleConnected();
    } catch (_) {
      if (!mounted) {
        return;
      }

      setState(() {
        _error = 'Could not connect your Google account.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _connecting = false;
        });
      }
    }
  }

  // ==========================================================
  // SKIP
  // ==========================================================

  Future<void> _skip() async {
    if (_connecting) {
      return;
    }

    await context.read<CloudBackupProvider>().skipBackupOnboarding();

    if (!mounted) {
      return;
    }

    Navigator.of(context).pop();
  }

  // ==========================================================
  // BUILD
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Align(
      alignment: Alignment.bottomCenter,
      child: Container(
        decoration: BoxDecoration(
          color: colors.surfaceContainerLow,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppShapes.sheetTop),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 22),
                decoration: BoxDecoration(
                  color: colors.onSurfaceVariant.withValues(alpha: 0.32),
                  borderRadius: BorderRadius.circular(AppShapes.pill),
                ),
              ),

              ExpressivePolygonBadge(
                icon: Icons.cloud_done_outlined,
                color: colors.onPrimaryContainer,
                backgroundColor: colors.primaryContainer,
                polygon: ExpressivePolygon.cookie9,
                size: 66,
                iconSize: 30,
              ),

              const SizedBox(height: 17),

              Text(
                'Keep your library safe',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),

              const SizedBox(height: 8),

              Text(
                'Connect your Google account to automatically '
                'back up your Watcher library, progress, notes '
                'and reminder data.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: AppTextSize.compact,
                  height: 1.45,
                  color: colors.onSurfaceVariant,
                ),
              ),

              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  onPressed: _connecting ? null : _continueWithGoogle,
                  style: FilledButton.styleFrom(shape: const StadiumBorder()),
                  child: _connecting
                      ? SizedBox(
                          width: 21,
                          height: 21,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: colors.onPrimary,
                          ),
                        )
                      : const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            Icon(Icons.account_circle_outlined, size: 20),
                            SizedBox(width: 9),
                            Text(
                              'Continue with Google',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                ),
              ),

              if (_error != null) ...<Widget>[
                const SizedBox(height: 10),

                Container(
                  width: double.infinity,

                  padding: const EdgeInsets.all(10),

                  decoration: BoxDecoration(
                    color: colors.error.withValues(alpha: 0.08),

                    borderRadius: BorderRadius.circular(AppShapes.md),
                  ),

                  child: Text(
                    _error!,

                    textAlign: TextAlign.center,

                    style: TextStyle(
                      color: colors.error,
                      fontSize: AppTextSize.caption,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 8),

              SizedBox(
                width: double.infinity,

                height: 46,

                child: TextButton(
                  onPressed: _connecting ? null : _skip,

                  child: const Text('Skip for now • Use manual backup'),
                ),
              ),

              Text(
                'You can connect Google later from '
                'Settings → Data & Backup.',

                textAlign: TextAlign.center,

                style: TextStyle(
                  fontSize: AppTextSize.caption,
                  height: 1.35,
                  color: colors.onSurfaceVariant.withValues(alpha: 0.78),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
