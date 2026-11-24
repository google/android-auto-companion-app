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

import 'dart:developer';

import 'package:android_auto_companion/association_error.dart';
import 'package:android_auto_companion/association_manager.dart';
import 'package:android_auto_companion/car.dart';
import 'package:android_auto_companion/models/association_data.dart';
import 'package:android_auto_companion/routing/routes.dart' as routes;
import 'package:android_auto_companion/screens/association_error_page.dart';
import 'package:android_auto_companion/screens/car_details_page.dart';
import 'package:android_auto_companion/screens/pairing_code_page.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Provides navigation handling for pages that are part of an association flow.
///
/// Include this mixin when the page will handle any part of the association
/// flow. This mixin will react to changes in [AssociationData] and correctly
/// navigate to the next page in the flow. It will also navigate to an error
/// page if an error occurs during association.
///
/// This error page can also be utilized by the page that pulls in this mixin
/// by calling [navigateToAssociationErrorPage].
mixin AssociationNavigatorMixin<T extends StatefulWidget> on State<T>
    implements AssociationDataCallback {
  late AssociationManager _associationManager;

  @override
  void initState() {
    super.initState();
    _associationManager = Provider.of<AssociationManager>(
      context,
      listen: false,
    )..registerCallback(this);
  }

  @override
  void dispose() {
    super.dispose();
    _associationManager.unregisterCallback(this);
  }

  @override
  void onAssociationDataChanged(AssociationData data) {
    log('onAssociationDataChanged to state ${data.state}');

    switch (data.state) {
      case AssociationState.handshaking:
        Navigator.pushReplacementNamed(context, routes.connectingToCarRoute);
      case AssociationState.pinConfirmation:
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            // `AssociationData` guarantees that the `pairingCode` is non-null
            // when the state is `pinConfirmation`.
            builder: (_) => PairingCodePage(pairCode: data.pairingCode!),
          ),
        );
      case AssociationState.associated:
        // `AssociationData` guarantees that the `car` is non-null when the
        // state is `associated`.
        _handleAssociated(data.car!);
      case AssociationState.cancelled:
        // Nothing to be done when association is cancelled. This state occurs
        // if `clearCurrentAssociation` is called, which can happen if the user
        // exits the association or Bluetooth state has changed. Thus the
        // navigation that happens after this depends on that context and this
        // mixin will not handle navigation.
        break;
      default:
        navigateToAssociationErrorPage(error: data.error);
    }
  }

  /// Determines the next page to navigate to when association is completed for
  /// the given [car].
  ///
  /// If this association request was initiated by Setup Wizard, then account
  /// transfer setup is navigated to. Otherwise, the association details page is
  /// shown.
  Future<void> _handleAssociated(Car car) async {

    _navigateToCarDetailsPage(car);
  }

  void _navigateToCarDetailsPage(Car car) {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => CarDetailsPage(currentCar: car)),
      (_) => false,
    );
  }

  /// Displays a page that will convey to the user that an error has occurred
  /// during association.
  ///
  /// This page will replace the current page that is displaying on the screen.
  void navigateToAssociationErrorPage({AssociationError? error}) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => AssociationErrorPage(error: error)),
    );
  }
}
