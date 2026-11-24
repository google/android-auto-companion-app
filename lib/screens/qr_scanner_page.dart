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
import 'dart:developer';
import 'dart:math' show max;

import 'package:android_auto_companion/common_app_bar.dart';
import 'package:android_auto_companion/connection_manager.dart';
import 'package:android_auto_companion/permission_handler.dart'
    as permission_handler;
import 'package:android_auto_companion/screens/looking_for_car_page.dart';
import 'package:android_auto_companion/string_localizations.dart';
import 'package:android_auto_companion/values/dimensions.dart' as dimensions;
import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';

/// Sets the center of the cutoff relative to the height of the layout.
const _cutoutCenterYFactor = 1.9;

/// The height is relative to the width so the cutout is a rectangle.
const _cutoutHeightFactor = 1.1;

/// Callback invoked when QR code string values are recognized by the scanner.
typedef OnQrCodesDetected = Future<void> Function(List<String> codes);

/// Controller that abstracts the underlying QR code camera scanner plugin.
class QRScannerController {
  MobileScannerController? _controller;
  bool _streaming = false;

  /// Initializes the camera preview widget and starts scanning for QR codes.
  Future<Widget> initialize({required OnQrCodesDetected onCodesAvailable}) async {
    _streaming = true;
    final controller = MobileScannerController(
      formats: const [BarcodeFormat.qrCode],
    );
    _controller = controller;
    return MobileScanner(
      controller: controller,
      onDetect: (BarcodeCapture capture) {
        if (_streaming) {
          final values = capture.barcodes
              .map((b) => b.rawValue)
              .whereType<String>()
              .toList();
          if (values.isNotEmpty) {
            onCodesAvailable(values);
          }
        }
      },
    );
  }

  /// Pauses the barcode scanning stream.
  Future<void> pauseStream() async {
    _streaming = false;
    await _controller?.stop();
  }

  /// Disposes the underlying camera scanner.
  Future<void> dispose() async {
    _streaming = false;
    await _controller?.dispose();
  }
}

/// A page that shows the camera stream and scans for QR code automatically.
///
/// The camera stream allows the user to correctly point the phone at the QR
/// code. Once a QR code has been recognized, this screen will automatically
/// navigate to start association.
///
/// Shows a static page if the camera is not initialized, or permission denied.
class QRScannerPage extends StatefulWidget {
  final QRScannerController? plugin;

  QRScannerPage({Key? key, this.plugin}) : super(key: key);

  @override
  _QRScannerState createState() =>
      _QRScannerState(plugin ?? QRScannerController());
}

class _QRScannerState extends State<QRScannerPage> with WidgetsBindingObserver {
  final QRScannerController qrScanner;

  final _supportedDomains = [
    Uri(scheme: 'https', host: 'automotivecompanionapp.goog'),
  ];
  final _instructionPadding = 16.0;
  final _tipBottomPadding = 142.0;

  /// After the count down, display a snackbar.
  final _snackbarDelay = Duration(seconds: 5);
  final _snackbarBorderColor = Colors.white;
  final _snackbarTextColor = Color(0xCC202124);
  final _defaultColor = Colors.blueAccent;
  final _overlayColor = Color(0xFF202124);

  late ConnectionManager _connectionManager;

  Widget? _scannerPreview;

  bool _isCameraPermissionDialogShown = false;
  bool _isQrScannerInitialized = false;
  bool _isProcessingCode = false;

  Timer? _showSnackbar;
  bool _shouldShowTips = false;

  _QRScannerState(this.qrScanner);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _startSnackbarCountdown(),
    );
    _connectionManager = Provider.of<ConnectionManager>(context, listen: false);

    _ensureCameraPermission();
    _checkAndHandleCameraPermissions();
  }

  @override
  void dispose() {
    qrScanner.dispose();
    WidgetsBinding.instance.removeObserver(this);
    _showSnackbar?.cancel();
    super.dispose();
  }

  /// Checks camera permission and makes a request to user if necessary.
  ///
  /// Returns 'true' if camera permission is granted.
  Future<bool> _ensureCameraPermission() async {
    if (await _connectionManager.isCameraPermissionGranted) {
      return true;
    }

    log('Requesting camera permission');
    return await _connectionManager.requestCameraPermission();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) async {
    log('didChangeAppLifecycleState $state');
    if (state == AppLifecycleState.resumed) {
      await _checkAndHandleCameraPermissions();
    }
  }

  /// Verifies that the required camera permissions have been granted and
  /// acts accordingly.
  ///
  /// If they are not, then a dialog warning about missing permissions will be
  /// displayed. Otherwise, any such dialog will be dismissed and QR code
  /// scanner will be initialized.
  Future<void> _checkAndHandleCameraPermissions() async {
    if (!await _connectionManager.isCameraPermissionGranted) {
      log('Camera permission is not granted; showing permission dialog.');
      await _showCameraPermissionDialog();
      return;
    }

    // Permissions has been granted. Dismiss the dialog if it's still showing.
    if (_isCameraPermissionDialogShown) {
      Navigator.pop(context);
      _isCameraPermissionDialogShown = false;
    }

    if (!_isQrScannerInitialized) {
      await _initializeScanner();
    }
  }

  /// Displays a dialog warning that camera permission is missing but required.
  Future<void> _showCameraPermissionDialog() async {
    // Ensure only one dialog is displayed at a time.
    if (_isCameraPermissionDialogShown) {
      return;
    }

    _isCameraPermissionDialogShown = true;
    await permission_handler.showCameraPermissionDialog(
      context,
      onCancelPressed: Navigator.of(context).pop,
    );
    _isCameraPermissionDialogShown = false;
  }

  Future<void> _initializeScanner() async {
    final preview = await qrScanner.initialize(
      onCodesAvailable: _handleCodes,
    );
    _isQrScannerInitialized = true;

    if (mounted) {
      setState(() => _scannerPreview = preview);
    }
  }

  Future<void> _handleCodes(List<String> codes) async {
    if (_isProcessingCode) {
      return;
    }

    final uri = codes.map(_toUri).firstWhereOrNull(_hasValidSchemeAndAuthority);
    if (uri == null) {
      log('Barcodes did not contain supported URI. Ignored.');
      return;
    }

    // Acquire lock synchronously before the first await so queued frames cannot
    // trigger concurrent decodeUri/navigation calls.
    _isProcessingCode = true;
    var isNavigating = false;
    try {
      final action = await _connectionManager.decodeUri(uri);
      if (!mounted) {
        return;
      }
      if (action == UriAction.associate) {
        log('URI action is associate.');
        // Stop the scanner to avoid getting more callback.
        await qrScanner.pauseStream();
        if (!mounted) {
          return;
        }

        isNavigating = true;
        await Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => LookingForCarPage()),
        );
      }
    } finally {
      if (!isNavigating) {
        _isProcessingCode = false;
      }
    }
  }

  Uri? _toUri(String code) {
    Uri? uri;
    try {
      uri = Uri.parse(code);
      log('Parsed $uri');
    } on FormatException {
      log('Could not parse $code as URI.');
    }
    return uri;
  }

  /// Returns whether the URI uses supported scheme and authority.
  bool _hasValidSchemeAndAuthority(Uri? uri) {
    if (uri == null) {
      return false;
    }

    return _supportedDomains.any(
      (supported) =>
          uri.scheme == supported.scheme &&
          uri.authority == supported.authority,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scannerPreview = _scannerPreview;
    return Scaffold(
      appBar: commonAppBar(context),
      body: scannerPreview == null
          ? _initializingCameraPage
          : _buildPreviewWithOverlay(scannerPreview),
    );
  }

  Widget get _initializingCameraPage {
    final strings = StringLocalizations.of(context);

    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: dimensions.pageHorizontalPadding,
        ),
        child: Text(
          strings.initializingCameraAndPermissionAlertLabel,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
      ),
    );
  }

  /// Returns a widget that displays the camera feed for scanning a QR code.
  ///
  /// The widget overlays the preview that has a non-transparent cover with a
  /// square cutout in the center.
  Widget _buildPreviewWithOverlay(Widget preview) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;
        // The number is based on how the center of the cutout is calculated.
        final cutoutTop =
            height / _cutoutCenterYFactor - (width * _cutoutHeightFactor) / 2;

        return Stack(
          fit: StackFit.expand,
          alignment: AlignmentDirectional.center,
          children: [
            SizedBox.expand(child: preview),
            _overlay(width),
            // Top label
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SizedBox(
                height: max(0.0, cutoutTop),
                child: SingleChildScrollView(
                  child: Padding(
                    padding: EdgeInsets.only(top: _instructionPadding),
                    child: _scanToStartLabel,
                  ),
                ),
              ),
            ),
            // Description
            Positioned(
              top: max(0.0, cutoutTop),
              left: 0,
              right: 0,
              child: _scanToStartDescription,
            ),
            // Tips
            if (_shouldShowTips)
              Positioned(
                bottom: _tipBottomPadding,
                left: dimensions.featurePageHorizontalPadding,
                right: dimensions.featurePageHorizontalPadding,
                child: _scanTipsSnackbar,
              ),
            // Escape button
            Positioned(
              bottom: dimensions.pageBottomPadding,
              left: 0,
              right: 0,
              child: Center(child: _escapeButton),
            ),
          ],
        );
      },
    );
  }

  Widget get _scanTipsSnackbar {
    final strings = StringLocalizations.of(context);

    return Container(
      alignment: AlignmentDirectional.center,
      decoration: BoxDecoration(
        border: Border.all(
          width: dimensions.borderWidth,
          color: _snackbarBorderColor,
        ),
        borderRadius: BorderRadius.all(
          Radius.circular(dimensions.actionButtonRadius),
        ),
        color: _snackbarBorderColor,
      ),
      child: Padding(
        padding: EdgeInsets.all(dimensions.featurePageHorizontalPadding),
        child: Text(
          strings.snackbarReminder,
          style: Theme.of(context).textTheme.bodyLarge
              ?.merge(TextStyle(color: _snackbarTextColor)),
        ),
      ),
    );
  }

  /// A countdown to show a snackbar.
  ///
  /// The snackbar will be showing as long as the user is staying on this page.
  void _startSnackbarCountdown() {
    _showSnackbar = Timer(
      _snackbarDelay,
      () => setState(() {
        _shouldShowTips = true;
      }),
    );
  }

  Widget _overlay(double width) {
    return ClipPath(
      clipper: _CutoutClipper(width),
      child: Container(color: _overlayColor),
    );
  }

  Widget get _scanToStartLabel {
    final strings = StringLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: dimensions.commonPageHorizontalPadding,
      ),
      child: Text(
        strings.scanToStartLabel,
        style: Theme.of(context).textTheme.displayMedium,
        textAlign: TextAlign.left,
      ),
    );
  }

  Widget get _scanToStartDescription {
    final strings = StringLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: dimensions.commonPageHorizontalPadding,
      ),
      child: Text(
        strings.scanToStartDescription,
        style: Theme.of(context).textTheme.bodyLarge,
        textAlign: TextAlign.left,
      ),
    );
  }

  Widget get _escapeButton {
    final strings = StringLocalizations.of(context);
    return ButtonTheme(
      height: dimensions.actionButtonHeight,
      minWidth: dimensions.actionButtonWidth,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          minimumSize: Size(
            dimensions.mainButtonWidth,
            dimensions.mainButtonHeight,
          ),
          shape: StadiumBorder(),
        ),
        onPressed: () => Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => LookingForCarPage(enableScanDelay: true),
          ),
        ),
        child: Text(
          strings.connectWithoutQrCodeButtonLabel,
          style: Theme.of(context).textTheme.bodyLarge
              ?.merge(TextStyle(color: _defaultColor)),
        ),
      ),
    );
  }
}

/// A full-screen clipper with a square cutout in the center.
class _CutoutClipper extends CustomClipper<Path> {
  const _CutoutClipper(this.width);
  final double width;

  @override
  Path getClip(Size size) {
    // The overlay is a shape of a non-transparent full screen rectangle with
    // its center cut out as a rectangle.
    return Path.combine(
      PathOperation.difference,
      Path()..addRect(Rect.fromLTWH(0, 0, size.width, size.height)),
      Path()
        ..addRect(
          Rect.fromCenter(
            // Adjust the center of the clipper so that it lies at an
            // appropriate position of the page.
            center: Offset(size.width / 2, size.height / _cutoutCenterYFactor),
            width: width,
            height: width * _cutoutHeightFactor,
          ),
        )
        ..close(),
    );
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => true;
}
