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

import 'dart:async';

import 'package:android_auto_companion/association_manager.dart';
import 'package:android_auto_companion/connection_manager.dart';
import 'package:android_auto_companion/screens/looking_for_car_page.dart';
import 'package:android_auto_companion/screens/open_settings_alert_dialog.dart';
import 'package:android_auto_companion/screens/qr_scanner_page.dart';
import 'package:android_auto_companion/string_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:android_auto_companion/values/connected_device_constants.dart'
    as connected_device_constants;
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:provider/provider.dart';

import 'qr_scanner_page_test.mocks.dart';

const _initializingCameraAndPermissionAlertText = 'initializing camera';
const _connectWithoutQrCodeButtonLabel = 'connect without qr code';
const _scanToStartLabelText = 'scan to start';
const _scanToStartDescriptionText =
    "If you don't see a QR code on the screen, "
    'go to Settings > Companion Device';
const _snackbarReminderText = 'Get closer for easier QR code recognition';

class FakeQRScannerPreview extends StatelessWidget {
  const FakeQRScannerPreview({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}

class FakeQRScannerPlugin extends QRScannerController {
  bool initialized = false;
  bool streaming = false;
  OnQrCodesDetected? _callback;

  @override
  Future<Widget> initialize({
    required OnQrCodesDetected onCodesAvailable,
  }) async {
    initialized = true;
    streaming = true;
    _callback = onCodesAvailable;
    return const FakeQRScannerPreview();
  }

  @override
  Future<void> pauseStream() async {
    streaming = false;
  }

  @override
  Future<void> dispose() async {
    streaming = false;
  }

  void onCodesAvailable(List<String> codes) {
    if (streaming && _callback != null) {
      _callback!(codes);
    }
  }
}

@GenerateNiceMocks([MockSpec<MethodChannel>(), MockSpec<NavigatorObserver>()])
void main() {
  group('QR Scanner Page', () {
    late MockMethodChannel mockMethodChannel;
    late MockNavigatorObserver mockObserver;
    late ConnectionManager connectionManager;
    late FakeQRScannerPlugin fakeQRScannerPlugin;

    void _mockCameraPermissionGranted(bool isGranted) {
      when(
        mockMethodChannel.invokeMethod(
          connected_device_constants.IS_CAMERA_PERMISSION_GRANTED,
        ),
      ).thenAnswer((_) async => isGranted);
    }

    setUp(() {
      mockMethodChannel = MockMethodChannel();
      mockObserver = MockNavigatorObserver();
      connectionManager = ConnectionManager()
        ..setMockMethodChannel(mockMethodChannel);
      fakeQRScannerPlugin = FakeQRScannerPlugin();

      when(
        mockMethodChannel.invokeMethod(
          connected_device_constants.DECODE_URI,
          any,
        ),
      ).thenAnswer((_) async => true);
      when(
        mockMethodChannel.invokeMethod(
          connected_device_constants.IS_BLUETOOTH_ENABLED,
        ),
      ).thenAnswer((_) async => true);
      when(
        mockMethodChannel.invokeMethod(
          connected_device_constants.IS_BLUETOOTH_PERMISSION_GRANTED,
        ),
      ).thenAnswer((_) async => true);
      when(
        mockMethodChannel.invokeMethod(
          connected_device_constants.SCAN_FOR_CARS_TO_ASSOCIATE,
          any,
        ),
      ).thenAnswer((_) async => true);
      when(
        mockMethodChannel.invokeMethod(
          connected_device_constants.REQUEST_CAMERA_PERMISSION,
        ),
      ).thenAnswer((_) async => true);

      _mockCameraPermissionGranted(true);
    });

    Future<void> buildPage(WidgetTester tester) async {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<ConnectionManager>(create: (_) => connectionManager),
            Provider<AssociationManager>(
              create: (_) => AssociationManager(connectionManager),
            ),
          ],
          child: MaterialApp(
            home: QRScannerPage(plugin: fakeQRScannerPlugin),
            localizationsDelegates: [
              _QRScannerPageStringLocalizations.delegate,
            ],
            locale: const Locale('en', 'US'),
            navigatorObservers: [mockObserver],
          ),
        ),
      );
    }

    testWidgets('requests camera permission if not granted', (tester) async {
      _mockCameraPermissionGranted(false);

      await buildPage(tester);

      verify(
        mockMethodChannel.invokeMethod(
          connected_device_constants.REQUEST_CAMERA_PERMISSION,
          any,
        ),
      );
    });

    testWidgets('shows permission dialog if permission is not granted', (
      tester,
    ) async {
      _mockCameraPermissionGranted(false);

      await buildPage(tester);
      await tester.pumpAndSettle();

      expect(find.byType(OpenSettingsAlertDialog), findsOneWidget);
    });

    testWidgets(
      'dismisses permission dialog after permission is granted on app resume',
      (tester) async {
        _mockCameraPermissionGranted(false);
        await buildPage(tester);
        await tester.pumpAndSettle();
        expect(find.byType(OpenSettingsAlertDialog), findsOneWidget);

        _mockCameraPermissionGranted(true);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pumpAndSettle();

        expect(find.byType(OpenSettingsAlertDialog), findsNothing);
        expect(find.byType(FakeQRScannerPreview), findsOneWidget);
      },
    );

    testWidgets(
      'does not show preview if permission is not granted on resume',
      (tester) async {
        _mockCameraPermissionGranted(false);
        await buildPage(tester);
        await tester.pumpAndSettle();
        expect(find.byType(OpenSettingsAlertDialog), findsOneWidget);

        // Resuming but not granting permission.
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );

        expect(find.byType(FakeQRScannerPreview), findsNothing);
      },
    );

    testWidgets('shows initializing camera page with null preview', (
      tester,
    ) async {
      await buildPage(tester);

      expect(
        find.text(_initializingCameraAndPermissionAlertText),
        findsOneWidget,
      );
      expect(fakeQRScannerPlugin.initialized, equals(true));
    });

    testWidgets('shows preview after camera is initialized', (tester) async {
      await buildPage(tester);
      await tester.pump();

      expect(find.byType(FakeQRScannerPreview), findsOneWidget);
    });

    testWidgets('shows escape button on preview', (tester) async {
      await buildPage(tester);
      await tester.pump();

      expect(find.text(_connectWithoutQrCodeButtonLabel), findsOneWidget);
    });

    testWidgets('shows instruction on preview', (tester) async {
      await buildPage(tester);
      await tester.pump();

      expect(find.text(_scanToStartLabelText), findsOneWidget);
    });

    testWidgets('shows description on preview', (tester) async {
      await buildPage(tester);
      await tester.pump();

      expect(find.text(_scanToStartDescriptionText), findsOneWidget);
    });

    testWidgets('shows snackbar after 5 seconds on preview', (tester) async {
      await buildPage(tester);
      await tester.pump(Duration(seconds: 5));

      expect(find.text(_snackbarReminderText), findsOneWidget);
    });

    testWidgets('escape button opens looking for car page', (tester) async {
      await buildPage(tester);
      await tester.pump();

      await tester.tap(find.text(_connectWithoutQrCodeButtonLabel));
      await tester.pumpAndSettle();

      expect(find.byType(LookingForCarPage), findsOneWidget);
    });

    testWidgets('escape button enables delay on looking for car page', (
      tester,
    ) async {
      await buildPage(tester);
      await tester.pump();

      await tester.tap(find.text(_connectWithoutQrCodeButtonLabel));
      await tester.pumpAndSettle();

      final lookingForCarPage = tester.widget<LookingForCarPage>(
        find.byType(LookingForCarPage),
      );
      expect(lookingForCarPage.enableScanDelay, true);
    });

    testWidgets('shows looking for car page on recognized - custom scheme', (
      tester,
    ) async {
      await buildPage(tester);
      await tester.pump();

      fakeQRScannerPlugin.onCodesAvailable([
        'https://automotivecompanionapp.goog/associate',
      ]);
      await tester.pumpAndSettle();

      expect(find.byType(LookingForCarPage), findsOneWidget);
    });

    testWidgets('shows looking for car page on recognized - https', (
      tester,
    ) async {
      await buildPage(tester);
      await tester.pump();

      fakeQRScannerPlugin.onCodesAvailable([
        'https://automotivecompanionapp.goog/associate',
      ]);
      await tester.pumpAndSettle();

      expect(find.byType(LookingForCarPage), findsOneWidget);
    });

    testWidgets('pauses scanner stream on recognized qr code - custom scheme', (
      tester,
    ) async {
      await buildPage(tester);
      await tester.pump();
      expect(fakeQRScannerPlugin.streaming, isTrue);

      fakeQRScannerPlugin.onCodesAvailable([
        'https://automotivecompanionapp.goog/associate',
      ]);
      await tester.pump();

      // Stream must pause before route replacement disposes QRScannerPage.
      expect(fakeQRScannerPlugin.initialized, isTrue);
      expect(fakeQRScannerPlugin.streaming, isFalse);

      await tester.pumpAndSettle();
    });

    testWidgets('pauses scanner stream on recognized qr code - https', (
      tester,
    ) async {
      await buildPage(tester);
      await tester.pump();
      expect(fakeQRScannerPlugin.streaming, isTrue);

      fakeQRScannerPlugin.onCodesAvailable([
        'https://automotivecompanionapp.goog/associate',
      ]);
      await tester.pump();

      // Stream must pause before route replacement disposes QRScannerPage.
      expect(fakeQRScannerPlugin.initialized, isTrue);
      expect(fakeQRScannerPlugin.streaming, isFalse);

      await tester.pumpAndSettle();
    });

    testWidgets('shows looking for car page with scan disabled', (
      tester,
    ) async {
      await buildPage(tester);
      await tester.pump();

      fakeQRScannerPlugin.onCodesAvailable([
        'https://automotivecompanionapp.goog/associate',
      ]);
      await tester.pumpAndSettle();

      final lookingForCarPage = tester.widget<LookingForCarPage>(
        find.byType(LookingForCarPage),
      );
      expect(lookingForCarPage.enableScanDelay, false);
    });

    testWidgets('URI with unrecognized scheme is discarded', (tester) async {
      await buildPage(tester);
      await tester.pump();

      fakeQRScannerPlugin.onCodesAvailable([
        'https://demo.companiondevice.com/associate',
      ]);

      verifyNever(
        mockObserver.didReplace(
          newRoute: anyNamed('newRoute'),
          oldRoute: anyNamed('oldRoute'),
        ),
      );
    });

    testWidgets('URI with unrecognized authority is discarded', (tester) async {
      await buildPage(tester);
      await tester.pump();

      fakeQRScannerPlugin.onCodesAvailable([
        'companion://wrong.authority.com/associate',
      ]);

      verifyNever(
        mockObserver.didReplace(
          newRoute: anyNamed('newRoute'),
          oldRoute: anyNamed('oldRoute'),
        ),
      );
    });

    testWidgets(
      'URI with unrecognized path/action is discarded - custom scheme',
      (tester) async {
        when(
          mockMethodChannel.invokeMethod(
            connected_device_constants.DECODE_URI,
            any,
          ),
        ).thenAnswer((_) async => false);
        await buildPage(tester);
        await tester.pump();

        fakeQRScannerPlugin.onCodesAvailable([
          'https://automotivecompanionapp.goog/bad_path',
        ]);
        await tester.pump();

        verifyNever(
          mockObserver.didReplace(
            newRoute: anyNamed('newRoute'),
            oldRoute: anyNamed('oldRoute'),
          ),
        );
      },
    );

    testWidgets('URI with unrecognized path/action is discarded - https', (
      tester,
    ) async {
      when(
        mockMethodChannel.invokeMethod(
          connected_device_constants.DECODE_URI,
          any,
        ),
      ).thenAnswer((_) async => false);
      await buildPage(tester);
      await tester.pump();

      fakeQRScannerPlugin.onCodesAvailable([
        'https://automotivecompanionapp.goog/bad_path',
      ]);
      await tester.pump();

      verifyNever(
        mockObserver.didReplace(
          newRoute: anyNamed('newRoute'),
          oldRoute: anyNamed('oldRoute'),
        ),
      );
    });

    testWidgets('URI with unrecognized path/action is discarded - mixed', (
      tester,
    ) async {
      when(
        mockMethodChannel.invokeMethod(
          connected_device_constants.DECODE_URI,
          any,
        ),
      ).thenAnswer((_) async => false);
      await buildPage(tester);
      await tester.pump();

      fakeQRScannerPlugin.onCodesAvailable([
        'https://demo.companiondevice.com/associate',
      ]);
      await tester.pump();

      verifyNever(
        mockObserver.didReplace(
          newRoute: anyNamed('newRoute'),
          oldRoute: anyNamed('oldRoute'),
        ),
      );
    });

    testWidgets('ignores duplicate QR codes while decode is in progress', (
      tester,
    ) async {
      final decodeCompleter = Completer<bool>();
      when(
        mockMethodChannel.invokeMethod(
          connected_device_constants.DECODE_URI,
          any,
        ),
      ).thenAnswer((_) => decodeCompleter.future);

      await buildPage(tester);
      await tester.pump();

      const qrCode = 'https://automotivecompanionapp.goog/associate';
      fakeQRScannerPlugin.onCodesAvailable([qrCode]);
      fakeQRScannerPlugin.onCodesAvailable([qrCode]);
      fakeQRScannerPlugin.onCodesAvailable([qrCode]);

      decodeCompleter.complete(true);
      await tester.pumpAndSettle();

      verify(
        mockMethodChannel.invokeMethod(
          connected_device_constants.DECODE_URI,
          any,
        ),
      ).called(1);
      verify(
        mockObserver.didReplace(
          newRoute: anyNamed('newRoute'),
          oldRoute: anyNamed('oldRoute'),
        ),
      ).called(1);
      expect(find.byType(LookingForCarPage), findsOneWidget);
    });

    testWidgets('resumes scanning after non-associate URI decode completes', (
      tester,
    ) async {
      var callCount = 0;
      when(
        mockMethodChannel.invokeMethod(
          connected_device_constants.DECODE_URI,
          any,
        ),
      ).thenAnswer((_) async => ++callCount > 1);

      await buildPage(tester);
      await tester.pump();

      const qrCode = 'https://automotivecompanionapp.goog/associate';
      fakeQRScannerPlugin.onCodesAvailable([qrCode]);
      await tester.pump();

      expect(find.byType(LookingForCarPage), findsNothing);

      fakeQRScannerPlugin.onCodesAvailable([qrCode]);
      await tester.pumpAndSettle();

      verify(
        mockMethodChannel.invokeMethod(
          connected_device_constants.DECODE_URI,
          any,
        ),
      ).called(2);
      expect(find.byType(LookingForCarPage), findsOneWidget);
    });
  });
}

class _QRScannerPageStringLocalizations extends IntlStringLocalizations {
  @override
  String get initializingCameraAndPermissionAlertLabel =>
      _initializingCameraAndPermissionAlertText;

  @override
  String get connectWithoutQrCodeButtonLabel =>
      _connectWithoutQrCodeButtonLabel;

  @override
  String get scanToStartLabel => _scanToStartLabelText;

  static Future<StringLocalizations> load(Locale locale) =>
      SynchronousFuture(_QRScannerPageStringLocalizations());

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
      _QRScannerPageStringLocalizations.load(locale);

  @override
  bool shouldReload(LocalizationsDelegate<StringLocalizations> old) => false;
}
