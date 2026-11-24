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
import 'package:android_auto_companion/car.dart';
import 'package:android_auto_companion/common_app_bar.dart';
import 'package:android_auto_companion/connection_manager.dart';
import 'package:android_auto_companion/routing/association_navigator_mixin.dart';
import 'package:android_auto_companion/screens/bluetooth_warning_page.dart';
import 'package:android_auto_companion/string_localizations.dart';
import 'package:android_auto_companion/values/bluetooth_state.dart';
import 'package:android_auto_companion/values/dimensions.dart' as dimensions;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_svg/svg.dart';

const _buttonHorizontalPadding = 24.0;

/// Displays to the user that a car has been found with a given id.
///
/// This screen will prompt the user whether or not they wish to connect to the
/// car or to indicate that the car found isn't the one they're looking for.
class OneCarFoundPage extends StatefulWidget {
  final Car carToConnect;

  OneCarFoundPage({Key? key, required this.carToConnect}) : super(key: key);

  @override
  State createState() => OneCarFoundPageState();
}

@visibleForTesting
class OneCarFoundPageState extends State<OneCarFoundPage>
    with AssociationNavigatorMixin
    implements BluetoothStateCallback {
  late AssociationManager _associationManager;
  late ConnectionManager _connectionManager;

  @override
  void initState() {
    super.initState();
    _associationManager = Provider.of<AssociationManager>(
      context,
      listen: false,
    );
    _connectionManager = Provider.of<ConnectionManager>(context, listen: false)
      ..registerBluetoothStateCallback(this);
  }

  @override
  void dispose() {
    super.dispose();
    _connectionManager.unregisterBluetoothStateCallback(this);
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
        appBar: commonAppBar(context, onBackPressed: _navigateBack),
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
                padding: EdgeInsets.only(
                  left: dimensions.titleHorizontalPadding,
                  right: dimensions.titleHorizontalPadding,
                  bottom: dimensions.textSpacing,
                ),
                child: Text(
                  strings.vehicleFoundTitle(widget.carToConnect.name),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.displaySmall,
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: dimensions.pageHorizontalPadding,
                ),
                child: Text(
                  strings.connectConfirmationExplanation,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ),
              Expanded(
                child: SvgPicture.asset('assets/images/ill_carSignal.svg'),
              ),
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: dimensions.commonPageHorizontalPadding,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: Theme.of(context).primaryColor,
                      ),
                      onPressed: _navigateBack,
                      child: Text(strings.notMyCarButtonLabel),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        minimumSize: Size(
                          dimensions.smallActionButtonWidth,
                          dimensions.smallActionButtonHeight,
                        ),
                        shape: StadiumBorder(),
                        foregroundColor: Theme.of(context)
                            .colorScheme
                            .background,
                        backgroundColor: Theme.of(context).primaryColor,
                      ),
                      onPressed: () {
                        _associationManager.associateCar(widget.carToConnect);
                      },
                      child: Text(strings.connectButtonLabel),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void onBluetoothStateChanged(String newState) {
    if (newState == BluetoothState.off) {
      _navigateToBluetoothWarningPage();
    }
  }

  void _navigateBack() {
    _associationManager.clearCurrentAssociation();
    Navigator.of(context).pop();
  }

  void _navigateToBluetoothWarningPage() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => BluetoothWarningPage()),
    );
  }
}
