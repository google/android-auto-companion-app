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

import 'package:android_auto_companion/car.dart';
import 'package:android_auto_companion/common_app_bar.dart';
import 'package:android_auto_companion/screens/trusted_device_configuration_page.dart';
import 'package:android_auto_companion/string_localizations.dart';
import 'package:android_auto_companion/trusted_device_manager.dart';
import 'package:android_auto_companion/values/dimensions.dart' as dimensions;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Page introducing the Trusted Device Feature.
class TrustedDeviceIntroPage extends StatefulWidget {
  final Car associatedCar;

  TrustedDeviceIntroPage({Key? key, required this.associatedCar})
    : super(key: key);

  @override
  TrustedDeviceIntroPageState createState() => TrustedDeviceIntroPageState();
}

@visibleForTesting
class TrustedDeviceIntroPageState extends State<TrustedDeviceIntroPage>
    implements TrustAgentCallback {
  late TrustedDeviceManager _trustedDeviceManager;
  final _phoneUnlockImage = SvgPicture.asset('assets/images/phone_unlock.svg');

  @override
  void initState() {
    super.initState();
    _trustedDeviceManager = Provider.of<TrustedDeviceManager>(
      context,
      listen: false,
    )..registerTrustAgentCallback(this);
  }

  @override
  void dispose() {
    super.dispose();
    _trustedDeviceManager.unregisterTrustAgentCallback(this);
  }

  @override
  Widget build(BuildContext context) {
    final strings = StringLocalizations.of(context);

    return Scaffold(
      appBar: commonAppBar(
        context,
        onBackPressed: () {
          Navigator.pop(context);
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
              padding: EdgeInsets.only(
                left: dimensions.commonPageHorizontalPadding,
                right: dimensions.commonPageHorizontalPadding,
                bottom: dimensions.textSpacing,
              ),
              child: Text(
                strings.trustedDeviceFeatureIntroTitle,
                textAlign: TextAlign.start,
                style: Theme.of(context).textTheme.displayMedium,
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: dimensions.commonPageHorizontalPadding,
              ),
              child: Text(
                strings.trustedDeviceFeatureIntroContent,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
            Expanded(child: _phoneUnlockImage),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                minimumSize: Size(
                  dimensions.mainButtonWidth,
                  dimensions.mainButtonHeight,
                ),
                shape: StadiumBorder(),
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => TrustedDeviceConfigurationPage(
                      associatedCar: widget.associatedCar,
                    ),
                  ),
                );
              },
              child: Text(strings.continueButtonLabel),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void onEnrollmentCompleted(Car car) {
    _navigateBackIfCarIdMatches(car.id);
  }

  @override
  void onEnrollmentError(Car car, EnrollmentError error) {
    _navigateBackIfCarIdMatches(car.id);
  }

  @override
  void onUnenroll(String carId) {
    _navigateBackIfCarIdMatches(carId);
  }

  /// Checks if the given [carId] matches this widget's [associatedCar] and
  /// navigates back to the previous page if it does.
  void _navigateBackIfCarIdMatches(String carId) {
    if (carId == widget.associatedCar.id) {
      Navigator.pop(context);
    }
  }

  @override
  void onUnlockStatusChanged(String carId, UnlockStatus status) {}
}
