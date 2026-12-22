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

import 'package:android_auto_companion/string_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// String localizations to use when tests do not require string matching.
///
/// To use, simply add the location delegate and set the locale to `en`:
///
/// ```
/// await tester.pumpWidget(MaterialApp(
///   localizationsDelegates: [TestStringLocalizations.delegate],
///   locale: const Locale('en', 'US'),
///   ...
/// ));
/// ```
class TestStringLocalizations extends IntlStringLocalizations {
  static Future<StringLocalizations> load(Locale locale) =>
      SynchronousFuture(TestStringLocalizations());

  static const LocalizationsDelegate<StringLocalizations> delegate =
      _TestStringLocalizationsDelegate();
}

class _TestStringLocalizationsDelegate
    extends LocalizationsDelegate<StringLocalizations> {
  const _TestStringLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => locale.languageCode == 'en';

  @override
  Future<StringLocalizations> load(Locale locale) =>
      TestStringLocalizations.load(locale);

  @override
  bool shouldReload(LocalizationsDelegate<StringLocalizations> old) => false;
}
