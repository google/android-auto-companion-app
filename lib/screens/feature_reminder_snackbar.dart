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

import 'package:android_auto_companion/values/dimensions.dart' as dimensions;
import 'package:flutter/material.dart';

const _snackbarDuration = 3000;

/// A [Snackbar] that is used to remind when a feature service is turned on.
SnackBar FeatureReminderSnackbar(String text) {
  return SnackBar(
    content: Text(text),
    duration: const Duration(milliseconds: _snackbarDuration),
    width: dimensions.mainButtonWidth,
    padding: EdgeInsets.all(dimensions.textSpacing),
    behavior: SnackBarBehavior.floating,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(dimensions.actionButtonRadius),
    ),
  );
}
