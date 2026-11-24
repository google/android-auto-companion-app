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

import 'package:android_auto_companion/application_storage.dart';
import 'package:android_auto_companion/application_widget.dart';
import 'package:android_auto_companion/association_manager.dart';
import 'package:android_auto_companion/car.dart';
import 'package:android_auto_companion/messaging_channel_handler.dart';
import 'package:android_auto_companion/routing/routes.dart' as routes;
import 'package:android_auto_companion/screens/car_details_page.dart';
import 'package:android_auto_companion/screens/connecting_to_car_page.dart';
import 'package:android_auto_companion/screens/looking_for_car_page.dart';
import 'package:android_auto_companion/trusted_device_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:android_auto_companion/calendar_sync_service.dart';
import 'package:provider/provider.dart';

import 'connection_manager.dart';
import 'logging_manager.dart';
import 'string_localizations.dart';
import 'trusted_device_manager.dart';

const _primaryColor = Color(0xFF8AB4F8);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final connectionManager = ConnectionManager();
  final associatedCars = await connectionManager.fetchAssociatedCars();
  final applicationStorage = ApplicationStorage();

  // Directly start looking for car if the app is started with OOB data.
  final initialRoute = (await connectionManager.isNewOobDataAvailable)
      ? routes.lookingForCarRoute
      : routes.homeRoute;

  final lastSelectedCarId = await applicationStorage.fetchLastSelectedCarId();
  final connectedCars = await connectionManager.fetchConnectedCars();
  final currentCar = resolveCurrentCar(
    connectedCars,
    associatedCars,
    lastSelectedCarId,
  );
  final defaultHome = CarDetailsPage(currentCar: currentCar);

  const backgroundColor = Color(0xFF202124);
  const mainTextColor = Color(0xFFF8F9FA);
  const secondaryTextColor = Color(0xFF9AA0A6);

  final colorScheme = ColorScheme.dark().copyWith(
    primary: _primaryColor,
    background: backgroundColor,
    surface: Color(0xff282a2d),
    onPrimary: backgroundColor,
    onSecondary: secondaryTextColor,
    onBackground: mainTextColor,
    onSurface: mainTextColor,
    onError: backgroundColor,
  );

  final themeDataBase = ThemeData.from(
    colorScheme: colorScheme,
    textTheme: Typography.material2021().white.apply(
      displayColor: mainTextColor,
      bodyColor: secondaryTextColor,
    ),
  );
  final key = GlobalKey<NavigatorState>();
  final app = MaterialApp(
    routes: {
      routes.homeRoute: (_) => defaultHome,
      routes.lookingForCarRoute: (_) => LookingForCarPage(),
      routes.connectingToCarRoute: (_) => ConnectingPage(),
    },
    initialRoute: initialRoute,
    navigatorKey: key,
    title: 'Companion App',
    localizationsDelegates: [
      IntlStringLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    supportedLocales: [Locale('en', 'US')],
    theme: themeDataBase.copyWith(
      // If brightness is dark, ThemeData chooses the surface color for primary
      // and indicator color. Override this behavior.
      primaryColor: colorScheme.primary,
      indicatorColor: colorScheme.onPrimary,
      dividerColor: Color(0x1FFFFFFF),
      canvasColor: Color(0xff2B2C2F),
      switchTheme: SwitchThemeData(
        thumbColor: MaterialStateProperty.resolveWith((states) {
          if (states.contains(MaterialState.selected) &&
              !states.contains(MaterialState.disabled)) {
            return _primaryColor;
          }
          return null;
        }),
        trackColor: MaterialStateProperty.resolveWith((states) {
          if (states.contains(MaterialState.selected) &&
              !states.contains(MaterialState.disabled)) {
            return _primaryColor.withAlpha(0x80);
          }
          return null;
        }),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: MaterialStateProperty.resolveWith((states) {
          if (states.contains(MaterialState.selected) &&
              !states.contains(MaterialState.disabled)) {
            return _primaryColor;
          }
          return null;
        }),
      ),
      radioTheme: RadioThemeData(
        fillColor: MaterialStateProperty.resolveWith((states) {
          if (states.contains(MaterialState.selected) &&
              !states.contains(MaterialState.disabled)) {
            return _primaryColor;
          }
          return null;
        }),
      ),
      buttonTheme: themeDataBase.buttonTheme.copyWith(
        buttonColor: colorScheme.primary,
      ),
    ),
  );

  runApp(
    MultiProvider(
      providers: [
        Provider<ConnectionManager>(create: (_) => connectionManager),
        Provider<AssociationManager>(
          create: (_) => AssociationManager(connectionManager),
        ),
        Provider<TrustedDeviceManager>(create: (_) => TrustedDeviceManager()),
        Provider<CalendarSyncService>(create: (_) => CalendarSyncService()),
        Provider<MessagingMethodChannelHandler>(
          create: (_) => MessagingMethodChannelHandler(),
        ),
        Provider<ApplicationStorage>(create: (_) => ApplicationStorage()),
        Provider<TrustedDeviceStorage>(create: (_) => TrustedDeviceStorage()),
        Provider<LoggingManager>(create: (_) => LoggingManager()),
      ],
      child: ApplicationWidget(homeWidget: app, navigationKey: key),
    ),
  );
}

/// Returns the car that should be shown when the application starts.
///
/// Connected cars take precedence and are returned before any unconnected
/// ones.
@visibleForTesting
Car? resolveCurrentCar(
  List<Car> connectedCars,
  List<Car> associatedCars,
  String lastSelectedCarId,
) {
  // Connected cars take precedence since it's more likely that the user wants
  // to interact with a connected car.
  final carsToFilter = connectedCars.isEmpty ? associatedCars : connectedCars;

  // Default to the last car the user viewed. If that information is
  // missing, then select the first car from the list.
  return carsToFilter.isEmpty
      ? null
      : carsToFilter.firstWhere(
          (car) => car.id == lastSelectedCarId,
          orElse: () => carsToFilter.first,
        );
}
