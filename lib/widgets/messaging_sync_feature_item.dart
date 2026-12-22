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
import 'package:android_auto_companion/messaging_channel_handler.dart';
import 'package:android_auto_companion/screens/messaging_intro_page.dart';
import 'package:android_auto_companion/screens/messaging_page.dart';
import 'package:android_auto_companion/string_localizations.dart';
import 'package:android_auto_companion/widgets/feature_item.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Feature item that handles the messaging sync feature for the given
/// [currentCar].
class MessagingSyncFeatureItem extends StatefulWidget {
  final Car? currentCar;

  MessagingSyncFeatureItem({Key? key, this.currentCar}) : super(key: key);

  @override
  State createState() => _MessagingSyncFeatureItemState();
}

class _MessagingSyncFeatureItemState extends State<MessagingSyncFeatureItem> {
  late MessagingMethodChannelHandler _messagingChannelHandler;

  Car? _currentCar;
  var _isMessagingSyncFeatureEnabled = false;

  @override
  void initState() {
    super.initState();
    _currentCar = widget.currentCar;
    _messagingChannelHandler = Provider.of<MessagingMethodChannelHandler>(
      context,
      listen: false,
    );

    // The status of messaging sync only needs be triggered once. However, this
    // call is dependent on the BuildContext of this page, so wrap in a
    // PostFrameCallback to ensure it is available.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _updateMessagingSyncStatus(),
    );
  }

  void _updateMessagingSyncStatus() async {
    // This may run in a post-frame callback after the widget has already been
    // disposed (e.g. if it was built in a scrollable's cache extent and then
    // scrolled out), so guard against using a defunct context.
    if (!mounted) return;

    // Messaging sync is only available for Android devices.
    if (Theme.of(context).platform != TargetPlatform.android) return;

    final carId = _currentCar?.id;
    final isMessagingSyncEnabled = carId != null
        ? await _messagingChannelHandler.isMessagingSyncFeatureEnabled(carId)
        : false;

    if (!mounted) return;

    setState(() {
      _isMessagingSyncFeatureEnabled = isMessagingSyncEnabled;
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = StringLocalizations.of(context);

    return FeatureItem(
      onTap: () => _navigateToNextPage(_currentCar),
      icon: Image(image: AssetImage('assets/images/icon_msg.png')),
      title: strings.messagingTitle,
      subtitle: strings.messagingExplanation,
      status: _featureItemStatus,
    );
  }

  Future<void> _navigateToNextPage(Car? currentCar) async {
    if (currentCar == null) {
      return;
    }

    final nextPage = _isMessagingSyncFeatureEnabled
        ? MessagingPage(messagingSyncEnabled: true, carId: currentCar.id)
        : MessagingIntroPage(car: currentCar);

    await Navigator.push(context, MaterialPageRoute(builder: (_) => nextPage));

    // The state of messaging can be changed by the next page, so ensure
    // it is updated.
    _updateMessagingSyncStatus();
  }

  FeatureItemStatus get _featureItemStatus {
    if (_currentCar == null) {
      return FeatureItemStatus.requiresAssociation;
    } else if (_isMessagingSyncFeatureEnabled) {
      return FeatureItemStatus.enabled;
    } else {
      return FeatureItemStatus.disabled;
    }
  }
}
