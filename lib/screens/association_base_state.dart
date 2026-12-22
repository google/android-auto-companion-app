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

import 'package:android_auto_companion/association_manager.dart';
import 'package:android_auto_companion/common_app_bar.dart';
import 'package:android_auto_companion/connection_manager.dart';
import 'package:android_auto_companion/routing/association_navigator_mixin.dart';
import 'package:android_auto_companion/screens/bluetooth_warning_page.dart';
import 'package:android_auto_companion/values/bluetooth_state.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Common [State] class for pages that handle the association flow.
///
/// This class provides the functionality that listens for changes in
/// association state and will automatically navigate to the next step in the
/// flow base on this state.
///
/// When extending this class, override [buildBody] to provide the actual
/// contents of the page.
abstract class AssociationBaseState<T extends StatefulWidget> extends State<T>
    with AssociationNavigatorMixin
    implements BluetoothStateCallback, ConnectionCallback {
  late ConnectionManager _connectionManager;
  late AssociationManager _associationManager;

  @override
  void initState() {
    super.initState();
    _associationManager = Provider.of<AssociationManager>(
      context,
      listen: false,
    );

    _connectionManager = Provider.of<ConnectionManager>(context, listen: false)
      ..registerBluetoothStateCallback(this)
      ..registerConnectionCallback(this);
  }

  @override
  void dispose() {
    super.dispose();
    _connectionManager
      ..unregisterConnectionCallback(this)
      ..unregisterBluetoothStateCallback(this);
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      // Disallow back button presses during pairing code confirmation to
      // prevent accidental dismissal.
      onWillPop: () async => false,
      child: Scaffold(
        appBar: commonAppBar(
          context,
          onBackPressed: clearAssociationAndNavigateToStart,
        ),
        body: buildBody(context),
      ),
    );
  }

  /// Returns the widget that forms the main content of this page. Subclasses
  /// are expected to override this method.
  Widget buildBody(BuildContext context);

  @override
  void onBluetoothStateChanged(String state) {
    if (state != BluetoothState.on) {
      _navigateToBluetoothWarningPage();
    }
  }

  @override
  void onCarConnectionStatusChange(String carId, CarConnectionStatus status) {
    if (status == CarConnectionStatus.disconnected) {
      navigateToAssociationErrorPage();
    }
  }

  /// Cancels the current association and takes the user back to the starting
  /// screen.
  void clearAssociationAndNavigateToStart() {
    _associationManager.clearCurrentAssociation();
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  void _navigateToBluetoothWarningPage() {
    _associationManager.clearCurrentAssociation();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => BluetoothWarningPage()),
    );
  }
}
