import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../providers/auth_provider.dart';
import '../providers/care_ui_provider.dart';
import '../providers/tracker_provider.dart';
import '../widgets/sync_status_notice.dart';
import 'care/care_hub_screen.dart';
import 'care/education_library_screen.dart';
import 'doctor/doctor_dashboard_screen.dart';
import 'facilities/facilities_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';

/// Root authenticated shell: bottom navigation + persistent tabs.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;
  bool? _isOnline;
  bool _receivedConnectivityEvent = false;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  late final List<Widget?> _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = List<Widget?>.filled(5, null)..[0] = const DashboardScreen();
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen(
          _updateConnectivity,
          onError: (_) {},
        );
    unawaited(_readConnectivity());
  }

  Future<void> _readConnectivity() async {
    try {
      final results = await Connectivity().checkConnectivity();
      if (!_receivedConnectivityEvent) _updateConnectivity(results);
    } catch (_) {
      // Keep network state unknown when the platform cannot report it.
    }
  }

  void _updateConnectivity(List<ConnectivityResult> results) {
    _receivedConnectivityEvent = true;
    final isOnline = results.any((result) => result != ConnectivityResult.none);
    if (!mounted || _isOnline == isOnline) return;
    setState(() => _isOnline = isOnline);
  }

  @override
  void dispose() {
    _connectivitySubscription?.cancel();
    super.dispose();
  }

  void _go(int i) {
    if (_tabs[i] == null) {
      _tabs[i] = _buildTab(i);
    }
    if (i != _index) {
      setState(() => _index = i);
    }
  }

  Widget _buildTab(int index) {
    switch (index) {
      case 0:
        return const DashboardScreen();
      case 1:
        return const CareHubScreen();
      case 2:
        return const _CareDirectoryTab();
      case 3:
        return const EducationLibraryScreen();
      case 4:
        return const ProfileScreen();
      default:
        return const DashboardScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (auth.profileLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final pendingSyncCount = context.watch<TrackerProvider>().pendingSyncCount;
    if (auth.isDoctor) {
      // Role-aware shell only: doctor information is currently mock UI state.
      // No doctor fields are read or written to Firebase in this branch.
      return DoctorDashboardScreen(
        isOffline: _isOnline == false,
        pendingSyncCount: pendingSyncCount,
      );
    }
    final l = context.l10n;
    return Scaffold(
      body: Column(
        children: [
          if (_isOnline == false || pendingSyncCount > 0)
            SyncStatusNotice(
              isOffline: _isOnline == false,
              pendingSyncCount: pendingSyncCount,
            ),
          Expanded(
            child: IndexedStack(
              index: _index,
              children: [
                for (var i = 0; i < _tabs.length; i++)
                  _tabs[i] ?? const SizedBox.shrink(),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _go,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home),
            label: l.navHome,
          ),
          NavigationDestination(
            icon: const Icon(Icons.favorite_outline),
            selectedIcon: const Icon(Icons.favorite),
            label: l.navCare,
          ),
          NavigationDestination(
            icon: const Icon(Icons.local_hospital_outlined),
            selectedIcon: const Icon(Icons.local_hospital),
            label: l.navFindCare,
          ),
          NavigationDestination(
            icon: const Icon(Icons.menu_book_outlined),
            selectedIcon: const Icon(Icons.menu_book),
            label: l.navLearn,
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline),
            selectedIcon: const Icon(Icons.person),
            label: l.navProfile,
          ),
        ],
      ),
    );
  }
}

class _CareDirectoryTab extends StatelessWidget {
  const _CareDirectoryTab();

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final care = context.watch<CareUiProvider>();
    final viewState = care.isLoading && !care.hasLoaded
        ? FacilitiesViewState.loading
        : !care.hasLoaded && care.errorMessage != null
            ? FacilitiesViewState.error
            : FacilitiesViewState.content;
    return FacilitiesScreen(
      facilities: care.facilities,
      viewState: viewState,
      errorMessage: care.errorMessage,
      locationLabel: l.tr(
        'Douala · nearby facilities',
        'Douala · établissements proches',
      ),
      onRetry: care.retry,
      onRefresh: () => care.load(force: true),
      onFacilitySelected: care.selectFacility,
    );
  }
}
