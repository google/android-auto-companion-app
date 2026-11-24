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

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'connection_manager.dart';

/// Widget that handles the events which take effect during the whole lifetime
/// of the app.
class ApplicationWidget extends StatefulWidget {
  final Widget homeWidget;
  final GlobalKey<NavigatorState> navigationKey;

  ApplicationWidget({
    Key? key,
    required this.homeWidget,
    required this.navigationKey,
  }) : super(key: key);

  @override
  State createState() => ApplicationWidgetState();
}

@visibleForTesting
class ApplicationWidgetState extends State<ApplicationWidget>
    with WidgetsBindingObserver {
  late ConnectionManager _connectionManager;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _connectionManager = Provider.of<ConnectionManager>(context, listen: false);
  }

  @override
  void dispose() {
    super.dispose();
    WidgetsBinding.instance.removeObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) async {
    // Directly navigate to [LookingToCar] page if app is previously opened and
    // brought to foreground by QR code scan.
    if (state == AppLifecycleState.resumed &&
        await _connectionManager.isNewOobDataAvailable) {
      await widget.navigationKey.currentState?.pushNamed('/looking');
    }
  }

  @override
  Widget build(BuildContext context) => widget.homeWidget;
}
