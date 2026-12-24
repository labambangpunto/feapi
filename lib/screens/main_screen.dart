import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'atur_screen.dart';
import 'home_screen.dart';
import 'lainnya_screen.dart';
import 'pinjam_screen.dart';
import 'titip_screen.dart';
import 'transaksi_screen.dart';
import 'tukar_uang_screen.dart';
import 'utang_screen.dart';

class MainScreen extends ConsumerStatefulWidget {
  const MainScreen({super.key});

  @override
  ConsumerState<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends ConsumerState<MainScreen>
    with SingleTickerProviderStateMixin {
  int _selectedIndex = 0;
  int _previousIndex = 0;
  bool _isNavBarVisible = true;
  Duration? _sampleStartTime;
  double _sampleDelta = 0;
  bool? _sampleFromDrag;

  String? _cachedFotoBase64;
  Uint8List? _cachedFotoBytes;
  DateTime? _lastBackPressTime;

  late final AnimationController _navBarController;
  late final Animation<double> _navBarAnimation;

  static const Duration _transitionDuration = Duration(milliseconds: 260);
  static const Duration _navBarAnimDuration = Duration(milliseconds: 220);
  static const Duration _exitBackWindow = Duration(seconds: 2);
  static const double _fastScrollVelocityThreshold = 650.0;
  static const double _minFastScrollDistance = 20.0;
  static const int _minSampleWindowMs = 30;
  static const int _maxSampleGapMs = 180;

  static const List<Widget> _desktopPages = <Widget>[
    HomeScreen(),
    TransaksiScreen(),
    UtangScreen(),
    PinjamScreen(),
    TitipScreen(),
    TukarUangScreen(),
    AturScreen(),
  ];

  static const List<Widget> _mobilePages = <Widget>[
    HomeScreen(),
    TransaksiScreen(),
    UtangScreen(),
    PinjamScreen(),
    LainnyaScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _navBarController = AnimationController(
      vsync: this,
      duration: _navBarAnimDuration,
      value: 1.0,
    );
    _navBarAnimation = CurvedAnimation(
      parent: _navBarController,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
  }

  @override
  void dispose() {
    _navBarController.dispose();
    super.dispose();
  }

  void _resetScrollSample() {
    _sampleStartTime = null;
    _sampleDelta = 0;
    _sampleFromDrag = null;
  }

  void _setNavBarVisible(bool visible) {
    if (_isNavBarVisible == visible) return;
    setState(() {
      _isNavBarVisible = visible;
    });
    if (visible) {
      _navBarController.forward();
    } else {
      _navBarController.reverse();
    }
  }

  bool _handleMobileScrollNotification(ScrollNotification notification) {
    if (notification.metrics.axis != Axis.vertical) return false;

    if (notification is ScrollStartNotification) {
      final dragTs = notification.dragDetails?.sourceTimeStamp;
      _sampleStartTime =
          dragTs ?? SchedulerBinding.instance.currentSystemFrameTimeStamp;
      _sampleDelta = 0;
      _sampleFromDrag = dragTs != null;
      return false;
    }

    if (notification is ScrollEndNotification) {
      _resetScrollSample();
      return false;
    }

    if (notification is OverscrollNotification) {
      if (notification.overscroll < 0 &&
          notification.metrics.pixels <= notification.metrics.minScrollExtent) {
        _resetScrollSample();
        _setNavBarVisible(true);
      }
      return false;
    }

    if (notification is ScrollUpdateNotification) {
      final delta = notification.scrollDelta;
      if (delta == null || delta == 0) return false;

      if (notification.metrics.outOfRange) {
        if (notification.metrics.pixels <=
            notification.metrics.minScrollExtent) {
          _resetScrollSample();
          _setNavBarVisible(true);
        }
        return false;
      }

      if (notification.metrics.pixels <= notification.metrics.minScrollExtent &&
          delta < 0) {
        _resetScrollSample();
        _setNavBarVisible(true);
        return false;
      }

      final dragTs = notification.dragDetails?.sourceTimeStamp;
      final isFromDrag = dragTs != null;
      final now =
          dragTs ?? SchedulerBinding.instance.currentSystemFrameTimeStamp;
      final startTime = _sampleStartTime;

      if (startTime == null ||
          _sampleFromDrag != isFromDrag ||
          (delta > 0 && _sampleDelta < 0) ||
          (delta < 0 && _sampleDelta > 0) ||
          (now - startTime).inMilliseconds < 0 ||
          (now - startTime).inMilliseconds > _maxSampleGapMs) {
        _sampleStartTime = now;
        _sampleDelta = delta;
        _sampleFromDrag = isFromDrag;
        return false;
      }

      _sampleDelta += delta;
      final elapsedMs = (now - startTime).inMilliseconds;
      if (elapsedMs < _minSampleWindowMs) {
        return false;
      }

      final distance = _sampleDelta.abs();
      final velocityPxPerSec = distance / (elapsedMs / 1000.0);

      if (distance >= _minFastScrollDistance &&
          velocityPxPerSec >= _fastScrollVelocityThreshold) {
        _setNavBarVisible(_sampleDelta < 0);
      }

      _sampleStartTime = now;
      _sampleDelta = 0;
    }

    return false;
  }

  void _onItemTapped(int index) {
    if (index == _selectedIndex) return;
    _lastBackPressTime = null;
    _resetScrollSample();
    if (!_isNavBarVisible) {
      _isNavBarVisible = true;
      _navBarController.forward();
    }
    setState(() {
      _previousIndex = _selectedIndex;
      _selectedIndex = index;
    });
  }

  void _handleBackPress({required bool isAtHome}) {
    if (!isAtHome) {
      _lastBackPressTime = null;
      _onItemTapped(0);
      return;
    }

    final now = DateTime.now();
    if (_lastBackPressTime == null ||
        now.difference(_lastBackPressTime!) > _exitBackWindow) {
      _lastBackPressTime = now;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Tekan kembali sekali lagi untuk keluar'),
            duration: _exitBackWindow,
            behavior: SnackBarBehavior.floating,
          ),
        );
      return;
    }

    _lastBackPressTime = null;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    SystemNavigator.pop();
  }

  int _resolveMobileIndex(int desktopOrMobileIndex) {
    if (desktopOrMobileIndex < 4) return desktopOrMobileIndex;
    if (desktopOrMobileIndex <= 5) return 4; // Titip/Tukar -> Lainnya
    return 0; // Atur -> Home
  }

  Widget _buildSlidePage({
    required Widget page,
    required ValueKey<String> targetKey,
    required double direction,
    required bool isHorizontal,
  }) {
    return ClipRect(
      child: AnimatedSwitcher(
        duration: _transitionDuration,
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        layoutBuilder: (currentChild, previousChildren) {
          return Stack(
            fit: StackFit.expand,
            children: [...previousChildren, ?currentChild],
          );
        },
        transitionBuilder: (child, animation) {
          final isIncoming = child.key == targetKey;
          final offsetValue = isIncoming ? direction : -direction;
          final beginOffset = isHorizontal
              ? Offset(offsetValue, 0)
              : Offset(0, offsetValue);

          return SlideTransition(
            position: Tween<Offset>(
              begin: beginOffset,
              end: Offset.zero,
            ).animate(animation),
            child: child,
          );
        },
        child: KeyedSubtree(key: targetKey, child: page),
      ),
    );
  }

  Uint8List? _resolveProfileBytes(String? fotoBase64) {
    if (fotoBase64 == null || fotoBase64.isEmpty) {
      _cachedFotoBase64 = null;
      _cachedFotoBytes = null;
      return null;
    }
    if (_cachedFotoBase64 == fotoBase64) {
      return _cachedFotoBytes;
    }
    _cachedFotoBase64 = fotoBase64;
    try {
      _cachedFotoBytes = base64Decode(fotoBase64);
    } catch (_) {
      _cachedFotoBytes = null;
    }
    return _cachedFotoBytes;
  }

  Widget _buildProfileSettingsAvatar({
    required ColorScheme colorScheme,
    required Uint8List? fotoBytes,
    required bool isSelected,
    required String nama,
  }) {
    return Tooltip(
      message: nama,
      child: Container(
        key: const ValueKey('nav_rail_profile_avatar'),
        padding: const EdgeInsets.all(1),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: isSelected
                ? colorScheme.primary
                : colorScheme.outlineVariant,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: CircleAvatar(
          radius: 16,
          backgroundColor: colorScheme.primaryContainer,
          backgroundImage: fotoBytes != null ? MemoryImage(fotoBytes) : null,
          child: fotoBytes == null
              ? Icon(
                  Icons.person_rounded,
                  size: 16,
                  color: colorScheme.onPrimaryContainer,
                )
              : null,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final platform = Theme.of(context).platform;
    final enableAutoHideNavBar =
        !kIsWeb &&
        (platform == TargetPlatform.android || platform == TargetPlatform.iOS);

    final profil = ref.watch(profilProvider).value;
    final profilNama = (profil?['nama'] as String?)?.trim();
    final displayProfilNama =
        (profilNama != null && profilNama.isNotEmpty) ? profilNama : 'Pengguna';
    final profilFotoBytes = _resolveProfileBytes(
      profil?['fotoBase64'] as String?,
    );
    final colorScheme = Theme.of(context).colorScheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 600) {
          // Tata letak Desktop menggunakan NavigationRail
          final desktopIndex = _selectedIndex < _desktopPages.length
              ? _selectedIndex
              : 0;
          return PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, result) {
              if (didPop) return;
              _handleBackPress(isAtHome: desktopIndex == 0);
            },
            child: Scaffold(
            body: SafeArea(
              child: Row(
                children: [
                  SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                      ),
                      child: IntrinsicHeight(
                        child: NavigationRail(
                          selectedIndex: desktopIndex,
                          onDestinationSelected: _onItemTapped,
                          labelType: NavigationRailLabelType.selected,
                          destinations: [
                            const NavigationRailDestination(
                              icon: Icon(Icons.home),
                              label: Text('Home'),
                            ),
                            const NavigationRailDestination(
                              icon: Icon(Icons.list_alt),
                              label: Text('Transaksi'),
                            ),
                            const NavigationRailDestination(
                              icon: Icon(Icons.account_balance_wallet),
                              label: Text('Utang'),
                            ),
                            const NavigationRailDestination(
                              icon: Icon(Icons.handshake_outlined),
                              label: Text('Pinjam'),
                            ),
                            const NavigationRailDestination(
                              icon: Icon(Icons.inventory_2_outlined),
                              label: Text('Titip'),
                            ),
                            const NavigationRailDestination(
                              icon: Icon(Icons.currency_exchange_rounded),
                              label: Text('Tukar'),
                            ),
                            NavigationRailDestination(
                              icon: _buildProfileSettingsAvatar(
                                colorScheme: colorScheme,
                                fotoBytes: profilFotoBytes,
                                isSelected: false,
                                nama: displayProfilNama,
                              ),
                              selectedIcon: _buildProfileSettingsAvatar(
                                colorScheme: colorScheme,
                                fotoBytes: profilFotoBytes,
                                isSelected: true,
                                nama: displayProfilNama,
                              ),
                              label: const Text('Atur'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const VerticalDivider(thickness: 1, width: 1),
                  Expanded(
                    child: _buildSlidePage(
                      page: _desktopPages.elementAt(desktopIndex),
                      targetKey: ValueKey('desktop_$desktopIndex'),
                      direction: desktopIndex >= _previousIndex ? 1.0 : -1.0,
                      isHorizontal: false,
                    ),
                  ),
                ],
              ),
            ),
            ),
          );
        } else {
          // Tata letak Ponsel menggunakan NavigationBar
          final mobileIndex = _resolveMobileIndex(_selectedIndex);
          final prevMobileIndex = _resolveMobileIndex(_previousIndex);
          final outerMediaQuery = MediaQuery.of(context);
          final navBar = NavigationBar(
            height: 64,
            labelBehavior: NavigationDestinationLabelBehavior.alwaysHide,
            destinations: const [
              NavigationDestination(icon: Icon(Icons.home), label: 'Home'),
              NavigationDestination(
                icon: Icon(Icons.list_alt),
                label: 'Transaksi',
              ),
              NavigationDestination(
                icon: Icon(Icons.account_balance_wallet),
                label: 'Utang',
              ),
              NavigationDestination(
                icon: Icon(Icons.handshake_outlined),
                label: 'Pinjam',
              ),
              NavigationDestination(
                icon: Icon(Icons.grid_view_rounded),
                label: 'Lainnya',
              ),
            ],
            selectedIndex: mobileIndex,
            onDestinationSelected: _onItemTapped,
          );

          final mobileBody = _buildSlidePage(
            page: _mobilePages.elementAt(mobileIndex),
            targetKey: ValueKey('mobile_$mobileIndex'),
            direction: mobileIndex >= prevMobileIndex ? 1.0 : -1.0,
            isHorizontal: true,
          );

          final mobileScaffold = !enableAutoHideNavBar
              ? Scaffold(body: mobileBody, bottomNavigationBar: navBar)
              : Scaffold(
                  body: NotificationListener<ScrollNotification>(
                    onNotification: _handleMobileScrollNotification,
                    child: AnimatedBuilder(
                      animation: _navBarAnimation,
                      builder: (context, child) {
                        final restoredBottomPadding =
                            outerMediaQuery.padding.bottom *
                            (1.0 - _navBarAnimation.value);
                        final currentMedia = MediaQuery.of(context);
                        return MediaQuery(
                          data: currentMedia.copyWith(
                            padding: currentMedia.padding.copyWith(
                              bottom: restoredBottomPadding,
                            ),
                          ),
                          child: child!,
                        );
                      },
                      child: mobileBody,
                    ),
                  ),
                  bottomNavigationBar: AnimatedBuilder(
                    animation: _navBarAnimation,
                    builder: (context, child) {
                      return ClipRect(
                        child: Align(
                          alignment: Alignment.topCenter,
                          heightFactor: _navBarAnimation.value,
                          child: IgnorePointer(
                            ignoring: !_isNavBarVisible,
                            child: child,
                          ),
                        ),
                      );
                    },
                    child: navBar,
                  ),
                );

          return PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, result) {
              if (didPop) return;
              _handleBackPress(isAtHome: mobileIndex == 0);
            },
            child: mobileScaffold,
          );
        }
      },
    );
  }
}
