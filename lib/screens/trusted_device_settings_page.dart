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
import 'package:android_auto_companion/screens/trust_agent_enrollment_page.dart';
import 'package:android_auto_companion/screens/trusted_device_intro_page.dart';
import 'package:android_auto_companion/screens/unlock_history_page.dart';
import 'package:android_auto_companion/string_localizations.dart';
import 'package:android_auto_companion/trusted_device_manager.dart';
import 'package:android_auto_companion/trusted_device_storage.dart';
import 'package:android_auto_companion/values/dimensions.dart' as dimensions;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

const _listTileTopPadding = 2.0;

/// Trusted device feature main page. Shows feature enrollment status and also
/// allows user to turn on/off the feature.
class TrustedDeviceSettingsPage extends StatefulWidget {
  final Car car;

  TrustedDeviceSettingsPage({Key? key, required this.car}) : super(key: key);

  @override
  State<StatefulWidget> createState() => TrustedDeviceSettingsState();
}

@visibleForTesting
class TrustedDeviceSettingsState extends State<TrustedDeviceSettingsPage>
    implements TrustAgentCallback {
  late TrustedDeviceManager _trustedDeviceManager;
  late TrustedDeviceStorage _trustedDeviceStorage;

  var _isTrustedDeviceEnabled = false;
  var _isDeviceUnlockRequired = true;
  var _shouldShowUnlockNotification = true;

  @override
  void initState() {
    super.initState();
    _trustedDeviceStorage = Provider.of<TrustedDeviceStorage>(
      context,
      listen: false,
    );
    _trustedDeviceManager = Provider.of<TrustedDeviceManager>(
      context,
      listen: false,
    );
    _trustedDeviceManager.registerTrustAgentCallback(this);
    _updateConfigurationAndStatus();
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
      appBar: commonAppBar(context),
      body: SingleChildScrollView(
        padding: EdgeInsets.only(top: dimensions.appBarBottomPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: dimensions.commonPageHorizontalPadding,
              ),
              child: Text(
                strings.trustedDeviceTitle,
                style: Theme.of(context).textTheme.headlineMedium,
                textAlign: TextAlign.left,
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                dimensions.commonPageHorizontalPadding,
                dimensions.textSpacing,
                dimensions.commonPageHorizontalPadding,
                dimensions.featurePageTopPadding,
              ),
              child: Text(
                strings.trustedDeviceExplanation,
                style: Theme.of(context).textTheme.bodyLarge,
                textAlign: TextAlign.left,
              ),
            ),
            Padding(
              padding: EdgeInsets.only(
                left: dimensions.commonPageHorizontalPadding,
                right: dimensions.commonPageHorizontalPadding,
                bottom: dimensions.textSpacing,
              ),
              child: _toggleButton(),
            ),
            _divider(),
            if (_isTrustedDeviceEnabled) ..._enabledEntries(),
          ],
        ),
      ),
    );
  }

  @override
  void onEnrollmentCompleted(Car car) {
    if (car == widget.car) {
      _updateConfigurationAndStatus();
    }
  }

  @override
  void onEnrollmentError(Car car, EnrollmentError error) {
    // Ignored. An enrollment error on this page means that enrollment was
    // initiated from the IHU. So an appropriate error will be shown there
    // instead of the phone.
  }

  @override
  void onUnenroll(String carId) {
    if (carId == widget.car.id) {
      _updateConfigurationAndStatus();
    }
  }

  @override
  void onUnlockStatusChanged(String carId, UnlockStatus status) {
    // Ignored. Unlock status is not displayed on this page.
  }

  Widget _toggleButton() {
    final strings = StringLocalizations.of(context);
    return SizedBox(
      width: dimensions.mainButtonWidth,
      height: dimensions.mainButtonHeight,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          shape: StadiumBorder(),
          backgroundColor: _isTrustedDeviceEnabled
              ? Theme.of(context).colorScheme.surface
              : Theme.of(context).primaryColor,
          foregroundColor: _isTrustedDeviceEnabled
              ? Theme.of(context).primaryColor
              : Theme.of(context).colorScheme.onPrimary,
        ),
        onPressed: () async {
          if (_isTrustedDeviceEnabled) {
            _trustedDeviceManager.stopTrustAgentEnrollment(widget.car);
          } else {
            await _navigateToNextEnrollmentPage();
          }
          _updateConfigurationAndStatus();
        },
        child: Text(_isTrustedDeviceEnabled ? strings.turnOff : strings.turnOn),
      ),
    );
  }

  /// Navigates to intro page if it is the first time trusted device enrollment
  /// for this [widget.car], otherwise, directly navigate to enrollment page.
  Future<void> _navigateToNextEnrollmentPage() async {
    if (await _trustedDeviceStorage.isFirstTimeEnrollment(widget.car.id)) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => TrustedDeviceIntroPage(associatedCar: widget.car),
        ),
      );
    } else {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => TrustAgentEnrollmentPage(associatedCar: widget.car),
        ),
      );
    }
    _updateConfigurationAndStatus();
  }

  List<Widget> _enabledEntries() => [
    _unlockConfiguration(),
    _divider(),
    _recentActivity(),
    _unlockNotificationToggle(),
    _unlockNotificationExplanation(),
  ];

  Widget _divider() => Divider(color: Theme.of(context).dividerColor);

  Widget _unlockConfiguration() {
    final strings = StringLocalizations.of(context);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: dimensions.commonPageHorizontalPadding,
        vertical: dimensions.textSpacing,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(bottom: _listTileTopPadding),
            child: Text(
              strings.quickUnlockConfigurationLabel,
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.left,
            ),
          ),
          ListTile(
            // Overriding the default content padding to be aligned with other
            // contents on the page.
            contentPadding: EdgeInsets.symmetric(horizontal: 0.0),
            title: Text(
              strings.quickUnlockSecureOption,
              style: Theme.of(context).textTheme.bodyLarge
                  ?.apply(color: Theme.of(context).colorScheme.onBackground),
            ),
            trailing: Visibility(
              visible: _isDeviceUnlockRequired,
              child: Icon(Icons.check, color: Theme.of(context).primaryColor),
            ),
            onTap: () => setDeviceUnlockRequired(true),
          ),
          ListTile(
            contentPadding: EdgeInsets.symmetric(horizontal: 0.0),
            title: Text(
              strings.quickUnlockConvenientOption,
              style: Theme.of(context).textTheme.bodyLarge
                  ?.apply(color: Theme.of(context).colorScheme.onBackground),
            ),
            trailing: Visibility(
              visible: !_isDeviceUnlockRequired,
              child: Icon(Icons.check, color: Theme.of(context).primaryColor),
            ),
            onTap: () => setDeviceUnlockRequired(false),
          ),
          Text(
            _isDeviceUnlockRequired
                ? strings.secureOptionExplanation
                : strings.convenientOptionExplanation,
            style: Theme.of(context).textTheme.bodyMedium,
            textAlign: TextAlign.left,
          ),
        ],
      ),
    );
  }

  void setDeviceUnlockRequired(bool isRequired) {
    _trustedDeviceManager.setDeviceUnlockRequired(widget.car, isRequired);
    setState(() {
      _isDeviceUnlockRequired = isRequired;
    });
  }

  Widget _recentActivity() {
    final strings = StringLocalizations.of(context);
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => UnlockHistoryPage(car: widget.car)),
        );
      },
      child: Padding(
        padding: EdgeInsets.only(
          left: dimensions.commonPageHorizontalPadding,
          right: dimensions.commonPageHorizontalPadding,
          top: dimensions.textSpacing,
        ),
        child: Row(
          children: [
            Padding(
              padding: EdgeInsets.only(right: dimensions.smallIconPadding),
              child: Icon(
                Icons.access_time,
                size: dimensions.smallIconSize,
                color: Theme.of(context).primaryColor,
              ),
            ),
            Text(
              strings.recentUnlockActivityTitle,
              style: Theme.of(context).textTheme.titleMedium!
                  .apply(color: Theme.of(context).colorScheme.onBackground),
              textAlign: TextAlign.left,
            ),
          ],
        ),
      ),
    );
  }

  Widget _unlockNotificationToggle() {
    final strings = StringLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: dimensions.commonPageHorizontalPadding,
        vertical: dimensions.textSpacing,
      ),
      child: Row(
        children: [
          Padding(
            padding: EdgeInsets.only(right: dimensions.smallIconPadding),
            child: Icon(
              Icons.notifications_none,
              size: dimensions.smallIconSize,
              color: Theme.of(context).primaryColor,
            ),
          ),
          Text(
            strings.unlockNotificationTitle,
            style: Theme.of(context).textTheme.titleMedium!
                .apply(color: Theme.of(context).colorScheme.onBackground),
          ),
          Spacer(),
          Switch.adaptive(
            value: _shouldShowUnlockNotification,
            onChanged: (isToggled) {
              setState(() {
                _shouldShowUnlockNotification = isToggled;
                _trustedDeviceManager.setShowUnlockNotification(
                  widget.car,
                  isToggled,
                );
              });
            },
            activeColor: Theme.of(context).primaryColor,
          ),
        ],
      ),
    );
  }

  Widget _unlockNotificationExplanation() {
    final strings = StringLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: dimensions.commonPageHorizontalPadding,
      ),
      child: Text(
        strings.unlockNotificationExplanation,
        style: Theme.of(context).textTheme.bodyMedium,
      ),
    );
  }

  void _updateConfigurationAndStatus() async {
    final isTrustedDeviceEnabled = await _trustedDeviceManager
        .isTrustedDeviceEnrolled(widget.car);
    final isDeviceUnlockRequired = await _trustedDeviceManager
        .isDeviceUnlockRequired(widget.car);
    final shouldShowUnlockNotification = await _trustedDeviceManager
        .shouldShowUnlockNotification(widget.car);
    setState(() {
      _isTrustedDeviceEnabled = isTrustedDeviceEnabled;
      _isDeviceUnlockRequired = isDeviceUnlockRequired;
      _shouldShowUnlockNotification = shouldShowUnlockNotification;
    });
  }
}
