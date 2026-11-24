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
import 'package:android_auto_companion/connection_manager.dart';
import 'package:android_auto_companion/string_localizations.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

const _bodyPadding = 16.0;
const _topPadding = 52.0;

/// Car rename page, user can edit and save the current car name in this page.
class RenameCarPage extends StatefulWidget {
  final Car car;

  RenameCarPage({Key? key, required this.car}) : super(key: key);

  @override
  State<StatefulWidget> createState() => _RenameCarPageState();
}

class _RenameCarPageState extends State<RenameCarPage> {
  final _formKey = GlobalKey<FormState>();
  final _textFieldController = TextEditingController();
  late ConnectionManager _connectionManager;

  @override
  void initState() {
    super.initState();
    _connectionManager = Provider.of<ConnectionManager>(context, listen: false);
    _textFieldController.text = widget.car.name;
  }

  @override
  void dispose() {
    _textFieldController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = StringLocalizations.of(context);
    return Scaffold(
      appBar: commonAppBar(
        context,
        title: strings.renamePageTitle,
        actions: [
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).primaryColor,
            ),
            onPressed: _validateAndSaveName,
            child: Text(strings.saveButtonLabel),
          ),
        ],
      ),
      body: Container(
        child: Padding(
          padding: const EdgeInsets.only(
            top: _topPadding,
            left: _bodyPadding,
            right: _bodyPadding,
          ),
          child: Form(
            key: _formKey,
            child: TextFormField(
              controller: _textFieldController,
              decoration: InputDecoration(
                filled: true,
                fillColor: Theme.of(context).primaryColorDark,
                suffixIcon: IconButton(
                  onPressed: () => WidgetsBinding.instance.addPostFrameCallback(
                    (_) => _textFieldController.clear(),
                  ),
                  icon: Icon(Icons.clear),
                ),
              ),
              validator: (text) {
                if (text == null || text.isEmpty) {
                  return strings.renameErrorLabel;
                }
                return null;
              },
            ),
          ),
        ),
      ),
    );
  }

  /// Attempts to save a user-entered name as the new car name. If the save
  /// fails, the user is notified via a snackbar notification.
  void _validateAndSaveName() async {
    if (_formKey.currentState?.validate() != true) {
      return;
    }

    final success = await _connectionManager.renameCar(
      widget.car.id,
      _textFieldController.text,
    );

    if (success) {
      Navigator.pop(context);
      return;
    }

    // Display an error messages to the user if the save fails.
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(StringLocalizations.of(context).saveNameFailure)),
    );
  }
}
