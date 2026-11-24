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
import 'package:intl/intl.dart';

/// The localizations used in this application.
///
/// All strings that are shown in the UI should be defined here and then
/// retrieved from a [LocalizationsDelegate].
abstract class StringLocalizations {
  String get appBarBackLabel;
  String get startButtonLabel;
  String get cancelButtonLabel;
  String get doneButtonLabel;

  String get needsBluetoothWarning;
  String get bluetoothWarningTitle;
  String get bluetoothWarningExplanation;
  String get alertDialogOkButton;

  String versionNumberLabel(String versionNumber);

  // Welcome page.
  String get welcomeTitle;
  String get welcomeContent;
  String get disconnectedCarTitle;
  String get disconnectedCarContent;
  String get detectedCarTitle;
  String get detectedCarContent;
  String get connectedCarTitle;
  String get connectedCarContent;
  String get peerRemovedPairingInfoTitle;
  String get peerRemovedPairingInfoContent;
  String get bluetoothIsOffTitle;
  String get bluetoothIsOffContent;
  String get bluetoothRequirementExplanation;
  String get connectCarButtonLabel;

  // Passcode not set alert dialog.
  String get passcodeAlertDialogTitle;
  String get passcodeAlertDialogContent;
  String get openSettingsLabel;

  // Bluetooth permission not granted alert dialog.
  String get bluetoothPermissionAlertDialogTitleIos;
  String get bluetoothPermissionAlertDialogContentIos;
  String get bluetoothPermissionAlertDialogTitleAndroid;
  String get bluetoothPermissionAlertDialogContentAndroid;
  String get bluetoothPermissionAlertDialogTitleAndroidBeforeSdk29;
  String get bluetoothPermissionAlertDialogContentAndroidBeforeSdk29;
  String get bluetoothPermissionAlertDialogTitleAndroidSdk31;
  String get bluetoothPermissionAlertDialogContentAndroidSdk31;

  // Camera permission not granted alert dialog.
  String get cameraPermissionAlertDialogTitle;
  String get cameraPermissionAlertDialogContent;

  // Home page title.
  String get trustedDeviceTitle;
  String get trustedDeviceExplanation;

  // Google Service Promotional Page.
  String get googleServicesPromotionalTitle;
  String get googleServicesPromotionalExplanation;
  String get googleServicesGetStartedButton;
  String get googleServicesConnectAnywayButton;

  // Google Service Landing Page.
  String get googleServicesLandingTitle;
  String get googleServicesLandingExplanation;
  String get googleServicesContinueButton;

  // QR scanner page.
  String get initializingCameraAndPermissionAlertLabel;
  String get connectWithoutQrCodeButtonLabel;
  String get scanToStartLabel;
  String get scanToStartDescription;
  String get snackbarReminder;

  // Looking for car page.
  String get associationNamePrefix;
  String get lookingForCarTitle;
  String get lookingForCarExplanation;
  String get lookingForCarProgress;

  // One car found page.
  String vehicleFoundTitle(String name);
  String get connectConfirmationExplanation;
  String get notMyCarButtonLabel;
  String get connectButtonLabel;

  // Select car page title.
  String get selectCarTitle;
  String get selectCarExplanation;
  String get selectCarListTitle;
  String get refreshCarListButtonLabel;

  // Connecting page.
  String get connectingCarTitle;
  String get connectionRetryExplanation;
  String get connectionRetryButton;

  // Association error page.
  String get associationErrorPageTitle;
  String get associationErrorPageBody;
  String get associationPeerRemovedError;
  String get associationErrorPageConfirmButton;

  // Pairing code page.
  String get pairingCodeTitle;
  String get pairingCodeExplanation;

  // Rename car page.
  String get renamePageTitle;
  String get renameErrorLabel;
  String get saveButtonLabel;
  String get saveNameFailure;

  // Adding trusted device page.
  String get addingDeviceTitle;

  // Trust Agent enrollment page.
  String get enrollingTitle;
  String get enrollingExplanation;
  String get enrollingLoadingLabel;
  String get resendEnrollmentButtonLabel;
  String get resendEnrollmentTitle;
  String get resendEnrollmentBody;

  // Trust Agent enrollment error page.
  String get enrollingErrorTitle;
  String get enrollingErrorDescription;

  // Car details page.
  String get shortUnlockExplanation;
  String get remoteSetupDefaultTitle;
  String get remoteSetupDefaultExplanation;
  String get remoteSetupDialogTitle;
  String get remoteSetupDialogExplanation;
  String get remoteSetupDialogAcknowledgeButtonLabel;
  String get remoteSetupDialogConnectButtonLabel;
  String get calendarsTitle;
  String get calendarsExplanation;
  String get messagingTitle;
  String get messagingExplanation;
  String get settingsTitle;
  String get settingsExplanation;
  String get detectedState;
  String get connectedState;
  String get disconnectedState;
  String get bluetoothDisabled;
  String get featureOn;
  String get trustedDeviceFeatureExplanation;
  String get carListTitle;
  String get carListDescription;
  String get addCarButtonLabel;
  String get experimentalFeaturesLabel;
  String get removeCarDialogTitle;
  String get removeCarDialogContent;
  String get removeButtonLabel;
  String get reportIssueLabel;
  String get shareLogsLabel;
  String get shareLogsButtonLabel;
  String get generateLogsButtonLabel;
  String get selectLogsTitle;
  String get featureItemRequiresAssociationTitle;
  String get featureItemRequiresAssociationContent;
  String get featureItemRequiresAssociationButtonLabel;
  String get trustedDeviceSnackbar;
  String get calendarSyncSnackbar;
  String get messageSyncSnackbar;

  // Unlock history page.
  String get recentUnlockActivityTitle;
  String get today;
  String get yesterday;
  String get daysAgo;

  // Calendar Sync.
  String get calendarFeatureIntroButtonText;
  String get calendarFeatureIntroSubtitle;
  String get calendarFeatureIntroTitle;

  String get calendarSetupTitle;
  String get calendarSetupDescription;

  String get calendarSyncListTitle;
  String get calendarSyncButtonLabel;
  String get calendarScreenTitle;
  String get calendarSyncDescription;
  String get calendarSyncDefaultAccount;

  String get calendarPermissionsAlertDialogTitle;
  String get calendarPermissionsAlertDialogContent;
  String get noCalendarsFound;

  // Messaging setup flow page.
  String get messagingIntroTitle;
  String get messagingIntroSubtitle;
  String get messagingIntroSubtitleTwo;
  String get messagingSetupTitle;
  String get messagingSetupSubtitle;
  String get actionContinue;
  String get messagingPageTitle;
  String get messagingPageSubtitle;
  String get messagingFeatureSetupCTA;
  String get turnOn;
  String get turnOff;

  // Trusted device setup flow page.
  String get carNotConnectedWarningTitle;
  String get carNotConnectedWarningContent;
  String get trustedDeviceFeatureIntroTitle;
  String get trustedDeviceFeatureIntroContent;
  String get continueButtonLabel;
  String get quickUnlockTitle;
  String get quickUnlockContent;
  String get quickUnlockSecureOptionLabel;
  String get quickUnlockSecureOption;
  String get quickUnlockConvenientOptionLabel;
  String get quickUnlockConvenientOption;
  String get quickUnlockConfigurationLabel;
  String get secureOptionExplanation;
  String get convenientOptionExplanation;
  String get unlockNotificationTitle;
  String get unlockNotificationExplanation;

  // Experimental features page.
  String get experimentalFeaturesTitle;

  // Account transfer setup page.
  String get accountTransferSetupTitle;
  String get accountTransferCompletedTitle;
  String get accountTransferCompletedContent;

  // Remote setup feature item.
  String get workProfileDialogTitle;
  String get workProfileDialogContent;
  String get remoteSetupFeatureItemTitle;

  // Connection howitzer feature item.
  String get howitzerFeatureItemTitle;
  String get howitzerFeatureItemExplanation;
  String get howitzerPayloadSizeLabel;
  String get howitzerPayloadCountLabel;
  String get howitzerStartButtonLabel;

  // Dev panel Page.
  String get devPanelTitle;
  String get devPanelExplanation;
  String get accountTransferFeature;
  String get reportIssueButtonLabel;
  String get skipButtonLabel;

  static StringLocalizations of(BuildContext context) {
    return Localizations.of(context, StringLocalizations);
  }
}

/// The default implementation of [StringLocalizations].
///
/// It exposes a static [delegate] that Flutter uses to load this class
/// and expose it to the widget tree.
///
/// When it is loaded, Widgets inside of an app can retrieve it by using
/// [StringLocalizations.of].
class IntlStringLocalizations extends StringLocalizations {
  @override
  String get appBarBackLabel => Intl.message('Back');

  @override
  String get startButtonLabel => Intl.message('Start');

  @override
  String get cancelButtonLabel => Intl.message('Cancel');

  @override
  String get reportIssueLabel => Intl.message('Report an Issue');

  @override
  String get shareLogsLabel => Intl.message('Share Logs');

  @override
  String get shareLogsButtonLabel => Intl.message('Share');

  @override
  String get generateLogsButtonLabel => Intl.message('Generate Logs');

  @override
  String get selectLogsTitle => Intl.message('Share Selected Logs');

  @override
  String get featureItemRequiresAssociationTitle =>
      Intl.message('Connect your car first to activate this feature');

  @override
  String get featureItemRequiresAssociationContent => Intl.message(
    'Select "Connect car" from the main menu to pair your companion app to '
    'your vehicle',
  );

  @override
  String get featureItemRequiresAssociationButtonLabel =>
      Intl.message('Got it');

  @override
  String get doneButtonLabel => Intl.message('Done');

  @override
  String get needsBluetoothWarning => Intl.message(
    'Make sure Bluetooth is on and discoverable for your phone and car.',
  );

  @override
  String get bluetoothWarningTitle => Intl.message('Turn on Bluetooth');

  @override
  String get bluetoothWarningExplanation => Intl.message(
    'To connect to your car, this app needs Bluetooth. Turn on '
    'Bluetooth from your phone settings or quick settings, then go back.',
  );

  @override
  String get alertDialogOkButton => Intl.message('OK');

  @override
  String get passcodeAlertDialogTitle =>
      Intl.message('You need a passcode for this phone');

  @override
  String get passcodeAlertDialogContent => Intl.message(
    'Your phone needs a passcode in order to use it to unlock your profile. '
    'You can set one up in Settings.',
  );

  @override
  String get openSettingsLabel => Intl.message('Settings');

  @override
  String get trustedDeviceTitle => Intl.message('Unlock profile with phone');

  @override
  String get trustedDeviceExplanation => Intl.message(
    'Unlock your profile on the car screen automatically when your phone is '
    'nearby. You won\'t have to manually unlock every time.',
  );

  @override
  String get trustedDeviceSnackbar =>
      Intl.message('Your phone can now unlock your profile');

  @override
  String get calendarSyncSnackbar => Intl.message('Calendars are syncing');

  @override
  String get messageSyncSnackbar =>
      Intl.message('Messengers will appear as notifications');

  @override
  String get googleServicesPromotionalTitle => Intl.message(
    'Setup Google with '
    'your phone',
  );

  @override
  String get googleServicesPromotionalExplanation => Intl.message(
    'Customize Google Services and Google Assistant settings and select your '
    'favorite apps for the car',
  );

  @override
  String get googleServicesGetStartedButton => Intl.message('Get started');

  @override
  String get googleServicesConnectAnywayButton =>
      Intl.message('Connect anyway');

  @override
  String get googleServicesLandingTitle => Intl.message(
    'Customize Google for '
    'your car',
  );

  @override
  String get googleServicesLandingExplanation => Intl.message(
    'Customize Google Services and Google Assistant settings and select your '
    'favorite apps for the car',
  );

  @override
  String get googleServicesContinueButton => Intl.message('Continue');

  @override
  String get initializingCameraAndPermissionAlertLabel =>
      Intl.message('Initializing camera.');

  @override
  String get connectWithoutQrCodeButtonLabel =>
      Intl.message('Connect without QR code');

  @override
  String get scanToStartLabel =>
      Intl.message('Scan the QR code to get started');

  @override
  String get scanToStartDescription => Intl.message(
    "If you don't see a QR code on the screen, go to Settings > Companion "
    'Device',
  );

  @override
  String get snackbarReminder =>
      Intl.message('Get closer for easier QR code recognition');

  @override
  String get carNotConnectedWarningTitle =>
      Intl.message('This feature requires Bluetooth connection');

  @override
  String get carNotConnectedWarningContent => Intl.message(
    'Make sure your car and your phone are near each other and '
    'have Bluetooth turned on.',
  );

  @override
  String get associationNamePrefix => Intl.message('Vehicle ');

  @override
  String get lookingForCarTitle =>
      Intl.message('Go to your car screen to begin connecting');

  @override
  String get lookingForCarExplanation =>
      Intl.message('On your car screen, go to Settings > Companion Device');

  @override
  String get lookingForCarProgress => Intl.message('Looking for a car ...');

  @override
  String vehicleFoundTitle(String name) =>
      Intl.message('$name found', args: [name]);

  @override
  String get connectConfirmationExplanation =>
      Intl.message('Connect to this car?');

  @override
  String get notMyCarButtonLabel => Intl.message('Not my car');

  @override
  String get connectButtonLabel => Intl.message('Connect');

  @override
  String get selectCarTitle => Intl.message('Select your car');

  @override
  String get selectCarExplanation => Intl.message(
    'Select the car that matches the name displayed on your '
    'car screen',
  );

  @override
  String get selectCarListTitle => Intl.message('Nearby cars');

  @override
  String get refreshCarListButtonLabel => Intl.message('Refresh');

  @override
  String get connectingCarTitle => Intl.message('Connecting to Car');

  @override
  String get connectionRetryExplanation =>
      Intl.message('This is taking a long time...');

  @override
  String get connectionRetryButton => Intl.message('Try again?');

  @override
  String get associationErrorPageTitle => Intl.message('Something went wrong');

  @override
  String get associationErrorPageBody =>
      Intl.message('Try connecting to your car again.');

  @override
  String get associationPeerRemovedError => Intl.message(
    'Association failed because the Bluetooth pairing has been removed '
    'from the car but not this phone.\n\nGo to Settings -> Bluetooth, select '
    'the car then "Forget This Device".',
  );

  @override
  String get associationErrorPageConfirmButton => Intl.message('Retry');

  @override
  String versionNumberLabel(String versionNumber) =>
      Intl.message('Version $versionNumber', args: [versionNumber]);

  @override
  String get welcomeTitle => Intl.message('Welcome to Companion App');

  @override
  String get welcomeContent =>
      Intl.message('To set up these features, connect to your car');

  @override
  String get disconnectedCarTitle => Intl.message('Looking for');

  @override
  String get disconnectedCarContent => Intl.message(
    'Your car needs to be '
    'turned on and in range to be found',
  );

  @override
  String get detectedCarTitle => Intl.message('Connecting to');

  @override
  String get detectedCarContent => Intl.message(
    'Establishing connection to '
    'your car. This may take more than a few seconds',
  );

  @override
  String get connectedCarTitle => Intl.message('is connected');

  @override
  String get connectedCarContent => Intl.message(
    'Select each feature below to setup or manage your preferences',
  );

  @override
  String get peerRemovedPairingInfoTitle =>
      Intl.message('Could not connect to');

  @override
  String get peerRemovedPairingInfoContent => Intl.message(
    'Go to Settings -> Bluetooth, select this car then "Forget This Device".',
  );

  @override
  String get bluetoothIsOffTitle => Intl.message('Bluetooth is turned off');

  @override
  String get bluetoothIsOffContent =>
      Intl.message('Please turn on bluetooth on your phone');

  @override
  String get bluetoothRequirementExplanation => Intl.message(
    'Companion App '
    'uses your phone\'s Bluetooth to connect with your car',
  );

  @override
  String get connectCarButtonLabel => Intl.message('Connect car');

  @override
  String get pairingCodeTitle => Intl.message('Confirm pair code');

  @override
  String get pairingCodeExplanation =>
      Intl.message('Check that this code matches the one on your car screen');

  @override
  String get renamePageTitle => Intl.message('Edit vehicle name');

  @override
  String get renameErrorLabel => Intl.message('Car name cannot be empty');

  @override
  String get saveButtonLabel => Intl.message('Save');

  @override
  String get saveNameFailure =>
      Intl.message('Unable to save name. Please try again.');

  @override
  String get addingDeviceTitle => Intl.message('Adding car');

  @override
  String get enrollingTitle => Intl.message('Unlock your profile now');

  @override
  String get enrollingExplanation => Intl.message(
    'To let your phone unlock your profile, unlock it now on your car '
    'screen.',
  );

  @override
  String get enrollingLoadingLabel => Intl.message('Looking for car...');

  @override
  String get resendEnrollmentButtonLabel =>
      Intl.message('Not seeing a notification?');

  @override
  String get resendEnrollmentTitle =>
      Intl.message('A new notification has been sent');

  @override
  String get resendEnrollmentBody => Intl.message(
    'You may need to swipe from the top of the screen or go to your '
    'notifications',
  );

  @override
  String get enrollingErrorTitle => Intl.message('Something went wrong');

  @override
  String get enrollingErrorDescription => Intl.message(
    'Unfortunately, this feature could not be turned on at this time. '
    'Please try again.',
  );

  @override
  String get addCarButtonLabel => Intl.message('Connect to a new car');

  @override
  String get shortUnlockExplanation => Intl.message('Profile unlock');

  @override
  String get remoteSetupDefaultTitle =>
      Intl.message('Default value: Google services');

  @override
  String get remoteSetupDefaultExplanation =>
      Intl.message('Default value: Customize Assistant and apps');

  @override
  String get remoteSetupDialogTitle =>
      Intl.message('Set up Assistant and apps first');

  @override
  String get remoteSetupDialogExplanation => Intl.message(
    'We recommend completing Assistant and app setup from your phone '
    'first so you can skip it later in the car',
  );

  @override
  String get remoteSetupDialogAcknowledgeButtonLabel => Intl.message('Got it');

  @override
  String get remoteSetupDialogConnectButtonLabel =>
      Intl.message('Connect anyway');

  @override
  String get calendarsTitle => Intl.message('Calendars');

  @override
  String get calendarsExplanation =>
      Intl.message('View and navigate to your events');

  @override
  String get messagingTitle => Intl.message('Messaging');

  @override
  String get messagingExplanation =>
      Intl.message('Get your message notifications');

  @override
  String get settingsTitle => Intl.message('Remote Vehicle Settings');

  @override
  String get settingsExplanation =>
      Intl.message('Control your vehicle settings from your phone');

  @override
  String get detectedState => Intl.message('Detected');

  @override
  String get connectedState => Intl.message('Connected');

  @override
  String get disconnectedState => Intl.message('Not detected');

  @override
  String get bluetoothDisabled => Intl.message('Bluetooth is off');

  @override
  String get featureOn => Intl.message('On');

  @override
  String get trustedDeviceFeatureExplanation =>
      Intl.message('Auto-unlock profile with phone');

  @override
  String get recentUnlockActivityTitle => Intl.message('Recent activity');

  @override
  String get today => Intl.message('Today');

  @override
  String get yesterday => Intl.message('Yesterday');

  @override
  String get daysAgo => Intl.message('Days Ago');

  @override
  String get calendarFeatureIntroButtonText => Intl.message('Sync calendar');

  @override
  String get calendarFeatureIntroSubtitle => Intl.message(
    'See calendar event notifications, get directions, and more',
  );

  @override
  String get calendarFeatureIntroTitle => Intl.message('Find routes to events');

  @override
  String get calendarSetupTitle => Intl.message('Pick Calendars');

  @override
  String get calendarSetupDescription => Intl.message(
    'Turn on the calendars '
    'you would like to sync to your car.',
  );

  @override
  String get calendarSyncListTitle => Intl.message('Calendars');

  @override
  String get calendarSyncButtonLabel => Intl.message('Synchronize');

  @override
  String get calendarScreenTitle => Intl.message('Calendar');

  @override
  String get calendarSyncDescription => Intl.message(
    'While your phone is connected to this car, you can get notifications '
    'and directions for today’s events on the car screen.',
  );

  @override
  String get calendarSyncDefaultAccount => Intl.message('Other');

  @override
  String get calendarPermissionsAlertDialogTitle =>
      Intl.message('Calendar Permissions are required');

  @override
  String get calendarPermissionsAlertDialogContent => Intl.message(
    'You must grant access to your calendar to use this feature. '
    'Please grant and try again.',
  );

  @override
  String get noCalendarsFound =>
      Intl.message('There are no calendars available on your device.');

  @override
  String get messagingIntroTitle => Intl.message('Chat safely with friends');

  @override
  String get messagingIntroSubtitle => Intl.message(
    'Receive and respond to chat messages in notifications using your voice '
    'while driving.',
  );

  @override
  String get messagingIntroSubtitleTwo => Intl.message(
    'Messages may be shared with a third party, such as a digital assistant '
    'for voice transcription.',
  );

  @override
  String get actionContinue => Intl.message('Continue');

  @override
  String get messagingSetupTitle =>
      Intl.message('Grant access to notifications');

  @override
  String get messagingSetupSubtitle => Intl.message(
    'To display your chat messages on this car screen, [Companion app] '
    'needs to read your phone’s notifications.',
  );

  @override
  String get messagingPageTitle => Intl.message('Messaging');

  @override
  String get messagingPageSubtitle => Intl.message(
    'Allow your car to read notifications on your phone and'
    ' display them on your car screen.',
  );

  @override
  String get messagingFeatureSetupCTA => Intl.message(
    'To control whether an app sends messages to your car screen, '
    'open the app on your phone and check its notification settings.\n\n'
    'If notifications are turned on and the app supports cars, you\'ll '
    'see its messages.',
  );

  @override
  String get turnOn => Intl.message('Turn On');

  @override
  String get turnOff => Intl.message('Turn Off');

  @override
  String get carListTitle => Intl.message('My Cars');

  @override
  String get carListDescription =>
      Intl.message('Swipe to delete or rename cars');

  @override
  String get experimentalFeaturesLabel => Intl.message('Experimental features');

  @override
  String get removeCarDialogTitle => Intl.message('Remove this car?');

  @override
  String get removeCarDialogContent => Intl.message(
    'To re-connect, you\'ll need to go through the pairing process again.',
  );

  @override
  String get removeButtonLabel => Intl.message('Remove');

  @override
  String get trustedDeviceFeatureIntroTitle =>
      Intl.message('Use your phone to unlock your profile');

  @override
  String get trustedDeviceFeatureIntroContent => Intl.message(
    'When it\'s near your car, your phone can unlock your profile. You '
    'won\'t have to unlock it manually.',
  );

  @override
  String get quickUnlockTitle =>
      Intl.message('How do you want to unlock your profile?');

  @override
  String get quickUnlockContent =>
      Intl.message('Control when you want your phone to unlock your profile');

  @override
  String get quickUnlockSecureOptionLabel => Intl.message('More secure');

  @override
  String get quickUnlockSecureOption =>
      Intl.message('Only when phone is unlocked');

  @override
  String get quickUnlockConvenientOptionLabel =>
      Intl.message('More convenient');

  @override
  String get quickUnlockConvenientOption =>
      Intl.message('Even when phone is locked');

  @override
  String get continueButtonLabel => Intl.message('Continue');

  @override
  String get quickUnlockConfigurationLabel => Intl.message('When to use');

  @override
  String get secureOptionExplanation => Intl.message(
    'You must unlock your phone before it can unlock your profile',
  );

  @override
  String get convenientOptionExplanation => Intl.message(
    'Your profile will unlock automatically even if your phone is locked.',
  );

  @override
  String get unlockNotificationTitle => Intl.message('Notify when unlocked');

  @override
  String get unlockNotificationExplanation => Intl.message(
    'Receive a notification each time your phone unlocks your profile.',
  );

  @override
  String get experimentalFeaturesTitle => Intl.message('Experimental features');

  @override
  String get bluetoothPermissionAlertDialogTitleIos =>
      Intl.message('Allow "Companion App" to use Bluetooth');

  @override
  String get bluetoothPermissionAlertDialogContentIos => Intl.message(
    'This app needs Bluetooth to connect to your car. You can allow '
    'Bluetooth access in Settings.',
  );

  @override
  String get bluetoothPermissionAlertDialogTitleAndroid =>
      Intl.message('CompanionApp always needs location access');

  @override
  String get bluetoothPermissionAlertDialogTitleAndroidBeforeSdk29 =>
      Intl.message('CompanionApp needs location access');

  @override
  String get bluetoothPermissionAlertDialogTitleAndroidSdk31 =>
      Intl.message('CompanionApp needs access to nearby devices');

  @override
  String get bluetoothPermissionAlertDialogContentAndroid => Intl.message(
    'To connect whenever your car is nearby, allow access all the time',
  );

  @override
  String get bluetoothPermissionAlertDialogContentAndroidBeforeSdk29 =>
      Intl.message('To connect whenever your car is nearby, allow access');

  @override
  String get bluetoothPermissionAlertDialogContentAndroidSdk31 => Intl.message(
    'To use CompanionApp, grant access to nearby devices in app '
    'permission settings',
  );

  @override
  String get cameraPermissionAlertDialogTitle =>
      Intl.message('Allow "Companion App" to use your camera');

  @override
  String get cameraPermissionAlertDialogContent => Intl.message(
    'This app needs to use your camera to scan the QR code displayed by '
    'your car. You can grant camera access in the app settings',
  );

  @override
  String get accountTransferSetupTitle =>
      Intl.message('Setting up account transfer');

  @override
  String get accountTransferCompletedTitle =>
      Intl.message("Continue setup on your car's headunit");

  @override
  String get accountTransferCompletedContent =>
      Intl.message("Finish setting up your account on your car's headunit.");

  @override
  String get workProfileDialogTitle =>
      Intl.message('Remote setup is only available in personal account');

  @override
  String get workProfileDialogContent => Intl.message(
    'Install the companion app under your personal profile to use remote '
    'setup.',
  );

  @override
  String get remoteSetupFeatureItemTitle => Intl.message('Remote Setup');

  @override
  String get howitzerFeatureItemTitle => Intl.message('Connection Howitzer');

  @override
  String get howitzerFeatureItemExplanation =>
      Intl.message('Bandwidth testing');

  @override
  String get howitzerPayloadSizeLabel =>
      Intl.message('Enter payload size in bytes');

  @override
  String get howitzerPayloadCountLabel => Intl.message('Enter payload count');

  @override
  String get howitzerStartButtonLabel => Intl.message('Start');

  @override
  String get devPanelTitle => Intl.message('Dev Panel');

  @override
  String get devPanelExplanation => Intl.message(
    'Experimental features go here.\n'
    '\n'
    'This hidden page is intended for feature development use. Please kindly '
    'exit this page if you arrived here by accident ;)',
  );

  @override
  String get accountTransferFeature => Intl.message('Account Transfer');

  @override
  String get reportIssueButtonLabel => Intl.message('Report an Issue');

  @override
  String get skipButtonLabel => Intl.message('Done');

  static Future<StringLocalizations> load(Locale locale) async {
    return Future.value(IntlStringLocalizations());
  }

  static const LocalizationsDelegate<StringLocalizations> delegate =
      _IntlStringLocalizationsDelegate();
}

class _IntlStringLocalizationsDelegate
    extends LocalizationsDelegate<StringLocalizations> {
  const _IntlStringLocalizationsDelegate();

  @override
  Future<StringLocalizations> load(Locale locale) =>
      IntlStringLocalizations.load(locale);

  @override
  bool isSupported(Locale locale) => true;

  @override
  bool shouldReload(LocalizationsDelegate<StringLocalizations> old) => false;
}
