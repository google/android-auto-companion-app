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

import 'package:android_auto_companion/logging_manager.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

/// Generic wrapper to track whether an item in the list is selected.
class ListItem<T> {
  bool isSelected = false;
  T value;
  ListItem(this.value);
}

/// Provider of the items wrapping a list of strings to be displayed in a
/// `TextItemsList`.
class TextItemsProvider {
  List<dynamic> items = []; // Label wrappers tracking selection.

  TextItemsProvider(List<String> labels) {
    for (final label in labels) {
      items.add(ListItem<String>(label));
    }
  }

  List getSelectedLabels() {
    final names = [];
    for (final item in items) {
      if (item.isSelected) {
        names.add(item.value);
      }
    }
    return names;
  }
}

/// Widget displaying a list of selectable log file items.
class FileItemList extends StatefulWidget {
  final List items;
  FileItemList(this.items);

  @override
  State<StatefulWidget> createState() => FileItemsState();
}

/// State managing the list of selected file names and their display.
class FileItemsState extends State<FileItemList>
    implements OnLogFilesUpdatedListener {
  late LoggingManager _loggingManager;

  @override
  void initState() {
    super.initState();
    _loggingManager = Provider.of<LoggingManager>(context, listen: false);
    _loggingManager.registerOnLogFilesUpdatedListener(this);
  }

  @override
  void dispose() {
    super.dispose();
    _loggingManager.unregisterOnLogFilesUpdatedListener(this);
  }

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: widget.items.length,
      itemBuilder: getListViewRow,
    );
  }

  @override
  void onLogFilesUpdated() async {
    final fileNames = await _loggingManager.fetchLogFileNames();
    setState(() {
      widget.items.clear();
      for (final name in fileNames) {
        widget.items.add(ListItem(name));
      }
    });
  }

  Widget getListViewRow(BuildContext context, int index) {
    final item = widget.items[index];

    return Container(
      child: ListTile(
        leading: Checkbox(
          value: item.isSelected,
          onChanged: (newValue) {
            setState(() {
              item.isSelected = newValue;
            });
          },
        ),
        title: Text(item.value, style: Theme.of(context).textTheme.titleMedium),
      ),
    );
  }
}
