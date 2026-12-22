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
import 'package:android_auto_companion/car.dart';
import 'package:android_auto_companion/connection_manager.dart';
import 'package:android_auto_companion/logging_manager.dart';
import 'package:android_auto_companion/screens/file_selection_dialog.dart';
import 'package:android_auto_companion/screens/looking_for_car_page.dart';
import 'package:android_auto_companion/screens/qr_scanner_page.dart';
import 'package:android_auto_companion/screens/rename_car_page.dart';
import 'package:android_auto_companion/string_localizations.dart';
import 'package:android_auto_companion/trusted_device_storage.dart';
import 'package:android_auto_companion/values/bluetooth_state.dart';
import 'package:android_auto_companion/values/dimensions.dart' as dimensions;
import 'package:android_auto_companion/widgets/calendar_sync_feature_item.dart';
import 'package:android_auto_companion/widgets/messaging_sync_feature_item.dart';
import 'package:android_auto_companion/widgets/trusted_device_feature_item.dart';
import 'package:collection/collection.dart' show IterableExtension;
import 'package:flutter/material.dart';
import 'package:android_auto_companion/calendar_sync_service.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';

const _statusIconSize = 12.0;
const _statusTitlePadding = 25.0;
const _bottomSheetPadding = 10.0;
const _bottomModalSheetHeightFactor = 0.88;
const _borderRadius = 20.0;
const _spacerTopFlex = 1;
const _spacerBottomFlex = 4;
const _bottomSheetIconSize = 30.0;
const _bottomSheetBoxSize = 50.0;
const _connectionStatusIconBorder = 65.0;
const _connectionStatusIconSize = 45.0;
const _nameLengthLimit = 16;
const _alwaysStoppedAnimationColor = Colors.white;
const circularProgressIndicatorColor = Color(0xFF8AB4F8);
const iconStrokeWidth = 2.0;
const _dismissibleHorizontalPadding = 25.0;
const _dismissibleIconSize = 32.0;

/// Page which shows car details including name and connection status, and also
/// provides entries for feature managers' configuration page.
class CarDetailsPage extends StatefulWidget {
  final Car? currentCar;

  CarDetailsPage({Key? key, this.currentCar}) : super(key: key);

  @override
  State createState() => CarDetailsPageState();
}

@visibleForTesting
class CarDetailsPageState extends State<CarDetailsPage>
    with WidgetsBindingObserver
    implements ConnectionCallback, BluetoothStateCallback {
  late CalendarSyncService _calendarSyncService;
  late TrustedDeviceStorage _trustedDeviceStorage;
  late ConnectionManager _connectionManager;
  late LoggingManager _loggingManager;
  late ApplicationStorage _applicationStorage;

  Car? _currentCar;
  var _associatedCars = <Car, CarConnectionStatus>{};

  String? _versionNumber;

  var _isLogSharingSupported = false;
  var _isBluetoothEnabled = false;
  var _hasDisplayedGoogleServicesPromotionalPage = false;
  var _isQrCodeSupported = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _calendarSyncService = Provider.of<CalendarSyncService>(
      context,
      listen: false,
    );
    _connectionManager = Provider.of<ConnectionManager>(context, listen: false)
      ..registerConnectionCallback(this)
      ..registerBluetoothStateCallback(this);

    _trustedDeviceStorage = Provider.of<TrustedDeviceStorage>(
      context,
      listen: false,
    );
    _loggingManager = Provider.of<LoggingManager>(context, listen: false);
    _applicationStorage = Provider.of<ApplicationStorage>(
      context,
      listen: false,
    );

    _currentCar = widget.currentCar;
    _storeLastSelectedCar();

    _updateCarList();

    _updateBluetoothState();
    _updateLogSharingSupportStatus();

    _fetchVersionInformation();
    _fetchIsQrCodeSupported();
    _fetchHasDisplayedPromotionalPage();
  }

  Future<void> _fetchVersionInformation() async {
    final packageInfo = await PackageInfo.fromPlatform();
    setState(() {
      _versionNumber = packageInfo.version;
    });
  }

  Future<void> _fetchIsQrCodeSupported() async {
    final isQrCodeSupported = await _connectionManager.isQrCodeSupported;
    setState(() {
      _isQrCodeSupported = isQrCodeSupported;
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
    _connectionManager
      ..unregisterConnectionCallback(this)
      ..unregisterBluetoothStateCallback(this);
  }

  /// Checks whether the promotional page has been displayed.
  ///
  /// This check is performed in the didChangeAppLifecycleState hook because
  /// tapping the "remote setup item" goes to the landing page.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _requestNotificationPermission();
    }
    _fetchHasDisplayedPromotionalPage();
  }

  Future<void> _requestNotificationPermission() async {
    final isGranted = await _connectionManager.isNotificationPermissionGranted;
    if (!isGranted) {
      _connectionManager.requestNotificationPermission();
    }
  }

  Future<void> _fetchHasDisplayedPromotionalPage() async {
    final hasDisplayedGoogleServicesPromotionalPage = await _applicationStorage
        .fetchHasDisplayedPromotionalPage();
    setState(() {
      _hasDisplayedGoogleServicesPromotionalPage =
          hasDisplayedGoogleServicesPromotionalPage;
    });
  }

  /// Remember the current car as the last car the user viewed.
  void _storeLastSelectedCar() {
    final id = _currentCar?.id;
    if (id == null) {
      return;
    }
    _applicationStorage.setLastSelectedCarId(id);
  }

  @override
  void onBluetoothStateChanged(String state) {
    setState(() {
      _isBluetoothEnabled = state == BluetoothState.on;
    });
  }

  @override
  void onCarConnectionStatusChange(String carId, CarConnectionStatus status) {
    final car = _associatedCars.keys.firstWhereOrNull((car) => car.id == carId);
    if (car == null) {
      return;
    }
    setState(() {
      _associatedCars[car] = status;
    });
  }

  @override
  Widget build(BuildContext context) {
    final currentCar = _currentCar;

    return Scaffold(
      appBar: AppBar(
        elevation: 0.0,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        iconTheme: Theme.of(context).iconTheme,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.only(
              top: dimensions.textSpacing,
              left: dimensions.commonPageHorizontalPadding,
              right: dimensions.commonPageHorizontalPadding,
            ),
            child: currentCar != null
                ? _connectionStatus(currentCar)
                : _noDetectedCars,
          ),
          // Features.
          Expanded(
            child: Container(
              color: Theme.of(context).colorScheme.surface,
              padding: EdgeInsets.only(
                top: dimensions.largeTextSpacing,
                left: dimensions.textSpacing,
              ),
              child: _featureList,
            ),
          ),
        ],
      ),
    );
  }

  Widget _bottomSheetAction(Car currentCar) {
    return RawMaterialButton(
      fillColor: Theme.of(context).colorScheme.surface,
      shape: CircleBorder(),
      constraints: BoxConstraints(
        maxWidth: _bottomSheetBoxSize,
        maxHeight: _bottomSheetBoxSize,
      ),
      padding: EdgeInsets.all(_bottomSheetPadding),
      onPressed: () {
        _carListBottomSheet();
      },
      onLongPress: () {
        _devPanelBottomSheet();
      },
      child: Icon(Icons.menu_outlined, size: _bottomSheetIconSize),
    );
  }

  /// A widget that displays the current version of the application.
  Widget _versionNumberText(String versionNumber) {
    final strings = StringLocalizations.of(context);

    return Padding(
      padding: EdgeInsets.only(top: dimensions.textSpacing),
      child: Text(
        strings.versionNumberLabel(versionNumber),
        style: Theme.of(context).textTheme.bodySmall!
            .apply(color: Theme.of(context).colorScheme.onSecondary),
      ),
    );
  }

  Widget get _connectCarButton {
    final strings = StringLocalizations.of(context);

    return RawMaterialButton(
      fillColor: Theme.of(context).primaryColor,
      constraints: BoxConstraints(
        minWidth: dimensions.smallActionButtonWidth,
        minHeight: dimensions.smallActionButtonHeight,
      ),
      shape: StadiumBorder(),
      onPressed: _connectCarButtonOnPressed,
      onLongPress: () {
        _devPanelBottomSheet();
      },
      child: Text(
        strings.connectCarButtonLabel,
        style: Theme.of(context).textTheme.bodyMedium
            ?.apply(color: Theme.of(context).scaffoldBackgroundColor),
      ),
    );
  }

  Future<void> _connectCarButtonOnPressed() async {
    Widget nextPage;
    if (_isQrCodeSupported) {
      nextPage = QRScannerPage();
    } else {
      nextPage = LookingForCarPage();
    }
    await Navigator.push(context, MaterialPageRoute(builder: (_) => nextPage));
  }

  /// Returns the page that starts a new association.
  Widget get _startAssociationPage {
    Widget nextPage;
    if (_isQrCodeSupported) {
      nextPage = QRScannerPage();
    } else {
      // Legacy app does not support QR code scanning, so we should directly
      // start BLE scanning and present result.
      nextPage = LookingForCarPage();
    }
    return nextPage;
  }

  /// If there are no detected cars, it will show a welcome phrase and provide a
  /// button to connect a car.
  Widget get _noDetectedCars {
    final strings = StringLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        Text(
          strings.welcomeTitle,
          textAlign: TextAlign.left,
          style: Theme.of(context).textTheme.displayMedium,
        ),
        Padding(
          padding: EdgeInsets.only(
            top: dimensions.textSpacing,
            bottom: dimensions.largeTextSpacing,
          ),
          child: Text(
            strings.welcomeContent,
            textAlign: TextAlign.left,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ),
        Align(
          alignment: Alignment.topLeft,
          child: Padding(
            padding: EdgeInsets.only(bottom: dimensions.largeTextSpacing),
            child: _connectCarButton,
          ),
        ),
      ],
    );
  }

  /// If there is a pre-associated car, it will determine its connection status.
  Widget _connectionStatus(Car car) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  height: _connectionStatusIconBorder,
                  width: _connectionStatusIconBorder,
                  child: _connectionStatusBorder(car),
                ),
                Icon(_connectionStatusIcon(), size: _connectionStatusIconSize),
              ],
            ),
            _bottomSheetAction(car),
          ],
        ),
        Padding(
          padding: EdgeInsets.only(
            top: dimensions.largeTextSpacing,
            right: dimensions.pageHorizontalPadding,
          ),
          child: Text(
            _connectionStatusTitle(car),
            textAlign: TextAlign.left,
            style: Theme.of(context).textTheme.displayMedium,
          ),
        ),
        Padding(
          padding: EdgeInsets.only(
            top: dimensions.textSpacing,
            bottom: dimensions.largeTextSpacing,
          ),
          child: Text(
            _connectionStatusContent(car),
            textAlign: TextAlign.left,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ),
      ],
    );
  }

  /// Shortens the displayed car name under length limit.
  String _displayName(Car car) {
    final ellipsis = '\u2026';
    final name = car.name;
    return name.length < _nameLengthLimit
        ? name
        : name.substring(0, _nameLengthLimit - 1) + ellipsis;
  }

  Widget _alwaysStoppedAnimation() {
    return CircularProgressIndicator(
      value: 1,
      valueColor: AlwaysStoppedAnimation(_alwaysStoppedAnimationColor),
    );
  }

  Widget _circularProgressIndicator() {
    return CircularProgressIndicator(
      color: circularProgressIndicatorColor,
      strokeWidth: iconStrokeWidth,
    );
  }

  Widget? _connectionStatusBorder(Car car) {
    final status = _associatedCars[car];
    return (status == CarConnectionStatus.connected || !_isBluetoothEnabled)
        ? _alwaysStoppedAnimation()
        : _circularProgressIndicator();
  }

  IconData _connectionStatusIcon() {
    return _isBluetoothEnabled
        ? Icons.directions_car_outlined
        : Icons.bluetooth_disabled_outlined;
  }

  String _connectionStatusTitle(Car car) {
    final strings = StringLocalizations.of(context);

    if (!_isBluetoothEnabled) {
      return strings.bluetoothIsOffTitle;
    }

    final _displayedCarName = _displayName(car);
    final ellipsis = '\u2026';

    final status = _associatedCars[car]!;
    return switch (status) {
      CarConnectionStatus.disconnected =>
        '${strings.disconnectedCarTitle} \n$_displayedCarName${ellipsis}',
      CarConnectionStatus.detected =>
        '${strings.detectedCarTitle} \n$_displayedCarName${ellipsis}',
      CarConnectionStatus.connected =>
        '$_displayedCarName \n${strings.connectedCarTitle}',
      CarConnectionStatus.peerRemovedPairingInfo =>
        '${strings.peerRemovedPairingInfoTitle} \n$_displayedCarName',
    };
  }

  String _connectionStatusContent(Car car) {
    final strings = StringLocalizations.of(context);

    if (!_isBluetoothEnabled) {
      return strings.bluetoothIsOffContent;
    }

    final status = _associatedCars[car]!;
    return switch (status) {
      CarConnectionStatus.disconnected => strings.disconnectedCarContent,
      CarConnectionStatus.detected => strings.detectedCarContent,
      CarConnectionStatus.connected => strings.connectedCarContent,
      CarConnectionStatus.peerRemovedPairingInfo =>
        strings.peerRemovedPairingInfoContent,
    };
  }

  Widget get _featureList {
    return ListView(
      children: [

        // item status is updated when _currentCar changes. We should
        // understand what the reason is.
        TrustedDeviceFeatureItem(key: UniqueKey(), currentCar: _currentCar),
        CalendarSyncFeatureItem(key: UniqueKey(), currentCar: _currentCar),

        // Message sync feature entry, only for Android.
        if (Theme.of(context).platform == TargetPlatform.android)
          MessagingSyncFeatureItem(key: UniqueKey(), currentCar: _currentCar),
      ],
    );
  }

  void _updateBluetoothState() async {
    final isBluetoothEnabled = await _connectionManager.isBluetoothEnabled;
    setState(() {
      _isBluetoothEnabled = isBluetoothEnabled;
    });
  }

  void _updateLogSharingSupportStatus() async {
    final isLogSharingSupported = await _loggingManager.isLogSharingSupported;
    setState(() {
      _isLogSharingSupported = isLogSharingSupported;
    });
  }

  Widget _carItem(Car car) {
    final baseStyle = Theme.of(context).textTheme.titleMedium!;
    final isSelected = car.id == _currentCar?.id;
    final carNameStyle = isSelected
        ? baseStyle.apply(color: Theme.of(context).colorScheme.onBackground)
        : baseStyle;

    return Dismissible(
      key: Key(car.id),
      background: Container(
        color: Theme.of(context).primaryColor,
        padding: EdgeInsets.only(left: _dismissibleHorizontalPadding),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [Icon(Icons.edit_outlined, size: _dismissibleIconSize)],
        ),
      ),
      secondaryBackground: Container(
        color: Colors.red[300],
        padding: EdgeInsets.only(right: _dismissibleHorizontalPadding),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [Icon(Icons.delete_outlined, size: _dismissibleIconSize)],
        ),
      ),
      confirmDismiss: (direction) async {
        // Swiping in right direction to edit car name.
        if (direction == DismissDirection.startToEnd) {
          _navigateToEditNamePage(car);
        } else {
          // Swiping in left direction to delete the car.
          _showConfirmRemoveDialog(car);
        }
        return null;
      },
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: dimensions.smallIconPadding),
        child: Row(
          children: [
            Container(
              margin: EdgeInsets.only(
                left: dimensions.commonPageHorizontalPadding,
              ),
              width: _statusIconSize,
              height: _statusIconSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _associatedCars[car] == CarConnectionStatus.connected
                    ? Colors.green[300]
                    : Theme.of(context).dividerColor,
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: _statusTitlePadding),
              child: TextButton(
                onPressed: () {
                  // Close the bottom sheet if user selects the current car.
                  car.id == widget.currentCar?.id
                      ? Navigator.pop(context)
                      : Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(
                            builder: (_) => CarDetailsPage(currentCar: car),
                          ),
                          (_) => false,
                        );
                },
                child: Text(car.name, style: carNameStyle),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget get _bottomSheetAddCarButton {
    final strings = StringLocalizations.of(context);

    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        minimumSize: Size(
          dimensions.mainButtonWidth,
          dimensions.mainButtonHeight,
        ),
        shape: StadiumBorder(),
      ),
      onPressed: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => _startAssociationPage),
      ),
      child: Text(strings.addCarButtonLabel),
    );
  }

  Widget get _reportIssueEntry {
    final strings = StringLocalizations.of(context);

    return Center(
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          minimumSize: Size(
            dimensions.mainButtonWidth,
            dimensions.mainButtonHeight,
          ),
          shape: StadiumBorder(),
        ),
        onPressed: _showLogPicker,
        child: Text(strings.reportIssueButtonLabel),
      ),
    );
  }

  void _carListBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(_borderRadius),
      ),
      builder: (_) {
        return FractionallySizedBox(
          heightFactor: _bottomModalSheetHeightFactor,
          child: _carListPage,
        );
      },
    );
  }

  Widget get _carListPage {
    final strings = StringLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(
            top: dimensions.largeTextSpacing,
            left: dimensions.commonPageHorizontalPadding,
          ),
          child: Text(
            strings.carListTitle,
            style: Theme.of(context).textTheme.displayMedium,
          ),
        ),
        Padding(
          padding: EdgeInsets.only(
            top: dimensions.textSpacing,
            left: dimensions.commonPageHorizontalPadding,
            bottom: dimensions.textSpacing,
          ),
          child: Text(
            strings.carListDescription,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ),
        Expanded(
          child: ListView(
            children: [
              if (_associatedCars.isNotEmpty)
                Column(
                  children: [
                    for (final car in _associatedCars.keys) _carItem(car),
                  ],
                ),
            ],
          ),
        ),
        Spacer(flex: _spacerTopFlex),
        Center(
          child: Padding(
            padding: EdgeInsets.only(top: dimensions.textSpacing),
            child: _bottomSheetAddCarButton,
          ),
        ),
        Center(
          child: Padding(
            padding: EdgeInsets.only(
              top: dimensions.textSpacing,
              bottom: dimensions.pageBottomPadding,
            ),
            child: _skipButton,
          ),
        ),
      ],
    );
  }

  Widget _bottomSheetText(String text) {
    return Text(
      text,
      style: Theme.of(context).textTheme.titleMedium!
          .apply(color: Theme.of(context).colorScheme.onBackground),
    );
  }

  void _navigateToEditNamePage(Car currentCar) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => RenameCarPage(car: currentCar)),
    );
    Navigator.pop(context);
    _updateCarList();
  }

  // Send the selected log file names to the trusted device channel.
  void _shareLogs(fileNames) async {
    _loggingManager.shareLogs(fileNames);
  }

  void _generateLogFiles() async {
    _loggingManager.generateLogFiles();
  }

  // Display a list of logs that are available and allow the user to select
  // the logs they want to share.
  void _showLogPicker() async {
    final strings = StringLocalizations.of(context);
    final fileNames = await _loggingManager.fetchLogFileNames();
    final fileItemsProvider = TextItemsProvider(fileNames);

    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(
            strings.selectLogsTitle,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          content: Container(
            width: double.maxFinite,
            child: FileItemList(fileItemsProvider.items),
          ),
          actions: [
            TextButton(
              onPressed: Navigator.of(context).pop,
              child: Text(
                strings.cancelButtonLabel,
                style: Theme.of(context).textTheme.labelLarge!
                    .copyWith(color: Theme.of(context).primaryColor),
              ),
            ),
            TextButton(
              onPressed: _generateLogFiles,
              child: Text(
                strings.generateLogsButtonLabel,
                style: Theme.of(context).textTheme.labelLarge!
                    .copyWith(color: Theme.of(context).primaryColor),
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _shareLogs(fileItemsProvider.getSelectedLabels());
              },
              child: Text(
                strings.shareLogsButtonLabel,
                style: Theme.of(context).textTheme.labelLarge!
                    .copyWith(color: Theme.of(context).primaryColor),
              ),
            ),
          ],
        );
      },
    );
  }

  /// Fetches the latest associated cars and their connection status.
  ///
  /// Only knows about the connected cars. Transitory statuses will be updated
  /// through onCarConnectionStatusChange() callback.
  void _updateCarList() async {
    final associatedCars = await _connectionManager.fetchAssociatedCars();
    final connected = await _connectionManager.fetchConnectedCars();
    setState(() {
      _associatedCars.clear();
      for (final car in associatedCars) {
        _associatedCars[car] = CarConnectionStatus.disconnected;
      }
      for (final car in connected) {
        _associatedCars[car] = CarConnectionStatus.connected;
      }
      _currentCar = _associatedCars.keys.firstWhereOrNull(
        (car) => car.id == _currentCar?.id,
      );
    });
  }

  void _showConfirmRemoveDialog(Car currentCar) {
    final strings = StringLocalizations.of(context);

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(strings.removeCarDialogTitle),
          content: Text(strings.removeCarDialogContent),
          actions: [
            TextButton(
              onPressed: Navigator.of(context).pop,
              child: Text(
                strings.cancelButtonLabel,
                style: Theme.of(context).textTheme.labelLarge!
                    .copyWith(color: Theme.of(context).primaryColor),
              ),
            ),
            TextButton(
              onPressed: () {
                _removeCurrentCar(currentCar);
                Navigator.of(context).popUntil((route) => route.isFirst);
              },
              child: Text(
                strings.removeButtonLabel,
                style: Theme.of(context).textTheme.labelLarge!
                    .apply(color: Colors.red[300]),
              ),
            ),
          ],
        );
      },
    );
  }

  void _removeCurrentCar(Car currentCar) async {
    await _calendarSyncService.disableCar(carId: currentCar.id);
    await _connectionManager.clearAssociation(currentCar.id);
    await _trustedDeviceStorage.resetStatus(currentCar.id);

    final associatedCars = await _connectionManager.fetchAssociatedCars();
    if (associatedCars.isNotEmpty) {
      setState(() {
        _currentCar = associatedCars.first;
      });
    } else {
      // Remove all the previous pages out so that clicking the back button will
      // not go back to the association process again.
      await Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => CarDetailsPage(currentCar: null)),
        (_) => false,
      );
    }
  }

  void _devPanelBottomSheet() {
    final strings = StringLocalizations.of(context);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(_borderRadius),
      ),
      builder: (_) {
        return FractionallySizedBox(
          heightFactor: _bottomModalSheetHeightFactor,
          child: Container(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.only(
                    top: dimensions.featurePageTopPadding,
                    left: dimensions.commonPageHorizontalPadding,
                    bottom: dimensions.textSpacing,
                  ),
                  child: Text(
                    strings.devPanelTitle,
                    textAlign: TextAlign.left,
                    style: Theme.of(context).textTheme.displayMedium,
                  ),
                ),
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: dimensions.commonPageHorizontalPadding,
                  ),
                  child: Text(
                    strings.devPanelExplanation,
                    textAlign: TextAlign.left,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ),
                Spacer(flex: _spacerTopFlex),
                Spacer(flex: _spacerBottomFlex),
                Center(child: _versionNumberText(_versionNumber!)),
                Spacer(flex: _spacerTopFlex),
                if (_isLogSharingSupported) _reportIssueEntry,
                Center(
                  child: Padding(
                    padding: EdgeInsets.only(
                      top: dimensions.textSpacing,
                      bottom: dimensions.pageBottomPadding,
                    ),
                    child: _skipButton,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget get _skipButton {
    final strings = StringLocalizations.of(context);

    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        minimumSize: Size(
          dimensions.mainButtonWidth,
          dimensions.mainButtonHeight,
        ),
        shape: StadiumBorder(),
      ),
      onPressed: _closeBottomSheet,
      child: Text(strings.skipButtonLabel),
    );
  }

  void _closeBottomSheet() {
    Navigator.pop(context);
  }
}
