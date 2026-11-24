// Copyright 2026 Google LLC
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//      http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.

import 'dart:async';

import 'package:android_auto_companion/association_manager.dart';
import 'package:android_auto_companion/car.dart';
import 'package:android_auto_companion/common_app_bar.dart';
import 'package:android_auto_companion/connection_manager.dart';
import 'package:android_auto_companion/permission_handler.dart'
    as permission_handler;
import 'package:android_auto_companion/routing/association_navigator_mixin.dart';
import 'package:android_auto_companion/screens/bluetooth_warning_page.dart';
import 'package:android_auto_companion/screens/one_car_found_page.dart';
import 'package:android_auto_companion/screens/select_car_page.dart';
import 'package:android_auto_companion/string_localizations.dart';
import 'package:android_auto_companion/values/bluetooth_state.dart';
import 'package:android_auto_companion/values/dimensions.dart' as dimensions;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// How long to scan for cars after one car has been found.
const _waitingForOtherCarsTimeout = Duration(seconds: 2);

/// Displays to the user that a scan for cars that can be associated is in
/// progress.
class LookingForCarPage extends StatefulWidget {
  /// `true` if this page will wait for a couple seconds during scanning to see
  /// if there are multiple cars that can be picked up. If this value is
  /// `false`, then this page will immediately move to the next one once a car
  /// is found.
  ///
  /// This value is `false` by default.
  final bool enableScanDelay;

  LookingForCarPage({Key? key, bool enableScanDelay = false})
    : enableScanDelay = enableScanDelay,
      super(key: key);

  @override
  State createState() => LookingForCarPageState();
}

class LookingForCarPageState extends State<LookingForCarPage>
    with WidgetsBindingObserver, AssociationNavigatorMixin
    implements BluetoothStateCallback, DiscoveryCallback {
  late AssociationManager _associationManager;
  late ConnectionManager _connectionManager;

  /// A list of names for cars that can be associated with.
  final _discoveredCars = <Car>{};

  /// A timer that starts after a car is discovered and determines when a
  /// navigation to the next page should occur.
  Timer? nextPageNavigationTimer;

  bool _isBluetoothPermissionDialogShown = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _associationManager = Provider.of<AssociationManager>(
      context,
      listen: false,
    );
    _connectionManager = Provider.of<ConnectionManager>(context, listen: false)
      ..registerBluetoothStateCallback(this)
      ..registerDiscoveryCallback(this);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _scanForCarsToAssociate();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _checkAndHandleBluetoothPermissions();
  }

  @override
  void dispose() {
    super.dispose();
    WidgetsBinding.instance.removeObserver(this);
    nextPageNavigationTimer?.cancel();
    _connectionManager
      ..unregisterBluetoothStateCallback(this)
      ..unregisterDiscoveryCallback(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) async {
    if (state == AppLifecycleState.resumed) {
      await _checkAndHandleBluetoothPermissions();
    }
  }

  /// Verifies that the required Bluetooth permissions have been granted and
  /// acts accordingly.
  ///
  /// If they are not, then a dialog warning about missing permissions will be
  /// displayed. Otherwise, any such dialog will be dismissed and a scan for
  /// associated cars started.
  Future<void> _checkAndHandleBluetoothPermissions() async {
    final permissionsGranted =
        await _connectionManager.isBluetoothPermissionGranted;
    if (!mounted) {
      return;
    }

    if (!permissionsGranted) {
      await _showBluetoothPermissionDialog();
      return;
    }

    // Otherwise, permissions granted. If the permission dialog is not shown,
    // it means the user did not just grant those permissions.
    if (!_isBluetoothPermissionDialogShown) {
      return;
    }

    // If the permission explanation dialog is shown, then dismiss it.
    _isBluetoothPermissionDialogShown = false;
    Navigator.pop(context);

    // Permissions are granted, so start a scan.
    _scanForCarsToAssociate();
  }

  /// Displays a dialog warning that Bluetooth permissions are missing but
  /// required.
  ///
  /// Note: this method calls `Theme.of`, which means that it cannot be called
  /// from `initState`.
  Future<void> _showBluetoothPermissionDialog() async {
    // Ensure only one dialog is displayed at a time.
    if (_isBluetoothPermissionDialogShown) {
      return;
    }

    _isBluetoothPermissionDialogShown = true;
    await permission_handler.showBluetoothPermissionDialog(context);
    _isBluetoothPermissionDialogShown = false;
  }

  @override
  Widget build(BuildContext context) {
    final strings = StringLocalizations.of(context);

    return WillPopScope(
      onWillPop: () async {
        _associationManager.clearCurrentAssociation();
        return true;
      },
      child: Scaffold(
        appBar: commonAppBar(
          context,
          onBackPressed: () {
            _associationManager.clearCurrentAssociation();
            Navigator.of(context).pop();
          },
        ),
        body: Container(
          alignment: Alignment.topCenter,
          padding: EdgeInsets.only(
            top: dimensions.appBarBottomPadding,
            bottom: dimensions.pageBottomPadding,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(
                  left: dimensions.titleHorizontalPadding,
                  right: dimensions.titleHorizontalPadding,
                  bottom: dimensions.textSpacing,
                ),
                child: Text(
                  strings.lookingForCarTitle,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.displaySmall,
                ),
              ),

              // Explanation text explaining why Bluetooth is required.
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: dimensions.pageHorizontalPadding,
                ),
                child: Text(
                  strings.lookingForCarExplanation,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ),

              Expanded(
                child: SvgPicture.asset(
                  'assets/images/ill_carScreenSettings.svg',
                ),
              ),

              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: dimensions.pageHorizontalPadding,
                ),
                child: Text(
                  strings.lookingForCarProgress,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void onCarDiscovered(Car car) {
    _discoveredCars.add(car);

    if (widget.enableScanDelay) {
      _navigateToNextPageWithTimer();
    } else {
      _navigateToOneCarFoundPage(car);
    }
  }

  /// Initializes a timer to wait for additional cars to be discovered and
  /// navigates to the next page based on how many cars were discovered before
  /// the timer expires.
  void _navigateToNextPageWithTimer() {
    // Ensure the next page navigation timer is only initialized once -- when
    // the first car is discovered.
    if (nextPageNavigationTimer != null) {
      return;
    }

    // Schedule a timer so that a scan will continue to run. At the end of the
    // timer, navigate based on how many total cars were discovered.
    nextPageNavigationTimer = Timer(_waitingForOtherCarsTimeout, () {
      final nextPage = _discoveredCars.length == 1
          ? OneCarFoundPage(carToConnect: _discoveredCars.first)
          : SelectCarPage(discoveredCars: _discoveredCars);

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => nextPage),
      );
    });
  }

  void _navigateToOneCarFoundPage(Car car) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => OneCarFoundPage(carToConnect: car)),
    );
  }

  @override
  void onBluetoothStateChanged(String newState) {
    _discoveredCars.clear();

    if (newState == BluetoothState.on) {
      _associationManager.scanForCarsToAssociate(
        StringLocalizations.of(context).associationNamePrefix,
      );
    } else {
      _navigateToBluetoothWarningPage();
    }
  }

  @override
  void onDiscoveryError() {
    navigateToAssociationErrorPage();
  }

  @override
  void onDiscoveryFailed() {
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  void _navigateToBluetoothWarningPage() {
    // Prevent a navigation to another page when navigating to the Bluetooth
    // warning page.
    nextPageNavigationTimer?.cancel();

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => BluetoothWarningPage()),
    );
  }

  Future<void> _scanForCarsToAssociate() async {
    if (!await _connectionManager.isBluetoothEnabled) {
      if (!mounted) {
        return;
      }
      _navigateToBluetoothWarningPage();
      return;
    }

    if (!await _connectionManager.isBluetoothPermissionGranted) {
      return;
    }

    if (!mounted) {
      return;
    }
    final namePrefix = StringLocalizations.of(context).associationNamePrefix;
    _associationManager.scanForCarsToAssociate(namePrefix);
  }
}
