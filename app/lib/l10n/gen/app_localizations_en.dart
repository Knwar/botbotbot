// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'botbotbot';

  @override
  String get homeEmptyTitle => 'No bot yet';

  @override
  String get homeEmptyMessage =>
      'Pair this phone with your server to talk to your bots.';

  @override
  String get homePairButton => 'Pair with your server';

  @override
  String get pairingTitle => 'Pair';

  @override
  String get pairingTabScan => 'Scan QR code';

  @override
  String get pairingTabEnter => 'Enter code';

  @override
  String get pairingScanAgain => 'Scan again';

  @override
  String get pairingScanHint =>
      'Point the camera at the QR code your server shows when you run the pair command.';

  @override
  String get pairingCameraUnavailable =>
      'The camera is not available. Allow camera access, or enter the code by hand.';

  @override
  String get pairingUrlLabel => 'Server address';

  @override
  String get pairingCodeLabel => 'Pairing code';

  @override
  String get pairingDeviceNameLabel => 'Name of this phone';

  @override
  String get pairingDefaultDeviceName => 'My phone';

  @override
  String get pairingSubmit => 'Pair';

  @override
  String get pairingWorking => 'Pairing…';

  @override
  String get pairingInvalidInput =>
      'Enter the server address and the pairing code.';

  @override
  String get pairingInvalidQr =>
      'That QR code is not a botbotbot pairing code.';

  @override
  String get pairingErrorCodeInvalid =>
      'That code is not right. Check it and try again.';

  @override
  String get pairingErrorCodeUsed =>
      'That code was already used. Ask your server for a new one.';

  @override
  String get pairingErrorCodeExpired =>
      'That code has expired. Ask your server for a new one.';

  @override
  String get pairingErrorBusy => 'Too many tries. Wait a minute and try again.';

  @override
  String get pairingErrorUnreachable =>
      'Could not reach the server. Check the address and try again.';

  @override
  String get pairingRevokedTitle => 'This phone was removed';

  @override
  String get pairingRevokedMessage => 'Pair again to keep using your bots.';

  @override
  String get pairingSignedOutTitle => 'You were signed out';

  @override
  String get pairingSignedOutMessage => 'Pair again to continue.';

  @override
  String get pairingUpdateTitle => 'Update needed';

  @override
  String pairingUpdateMessage(String minVersion) {
    String _temp0 = intl.Intl.selectLogic(minVersion, {
      'none': 'This server needs a newer version of the app. Update the app and pair again.',
      'other':
          'This server needs app version $minVersion or newer. Update the app and pair again.',
    });
    return '$_temp0';
  }

  @override
  String get settingsServer => 'Server';

  @override
  String get settingsNoServer => 'Not paired';

  @override
  String get settingsDevices => 'Devices';

  @override
  String get devicesThisPhone => 'This phone';

  @override
  String get devicesRevoked => 'Revoked';

  @override
  String get devicesNeverSeen => 'Never seen';

  @override
  String devicesLastSeen(DateTime when) {
    final intl.DateFormat whenDateFormat = intl.DateFormat.yMMMd(localeName);
    final String whenString = whenDateFormat.format(when);

    return 'Last seen $whenString';
  }

  @override
  String devicesDeviceLine(String platform, String seen) {
    return '$platform · $seen';
  }

  @override
  String get devicesRevoke => 'Revoke';

  @override
  String devicesRevokeTitle(String name) {
    return 'Revoke $name?';
  }

  @override
  String get devicesRevokeMessage =>
      'It is signed out at once and has to pair again.';

  @override
  String get devicesRevokeSelfMessage =>
      'This phone is signed out and goes back to pairing.';

  @override
  String get devicesCancel => 'Cancel';

  @override
  String get devicesRevokeFailed => 'Could not revoke the device. Try again.';

  @override
  String get devicesEmptyTitle => 'No devices';

  @override
  String get devicesEmptyMessage => 'Paired phones show up here.';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsBuild => 'Build';

  @override
  String get settingsPush => 'Notifications';

  @override
  String flavorName(String flavor) {
    String _temp0 = intl.Intl.selectLogic(flavor, {
      'dev': 'Development',
      'foss': 'Free software (F-Droid)',
      'store': 'Store',
      'other': 'Unknown',
    });
    return '$_temp0';
  }

  @override
  String pushStatus(String status) {
    String _temp0 = intl.Intl.selectLogic(status, {
      'unifiedPushNotSetUp': 'UnifiedPush, not set up yet',
      'storeNotAvailable': 'Not available yet in this build',
      'other': 'Unknown',
    });
    return '$_temp0';
  }

  @override
  String get stateLoading => 'Loading…';

  @override
  String get stateErrorTitle => 'Something went wrong';

  @override
  String get stateOfflineTitle => 'You\'re offline';

  @override
  String get stateOfflineMessage =>
      'Changes are kept and sent when you\'re back online.';

  @override
  String get stateRetry => 'Try again';

  @override
  String get notFoundTitle => 'Page not found';

  @override
  String get notFoundHome => 'Go home';

  @override
  String get notificationChannelApprovals => 'Approvals and questions';

  @override
  String get notificationPendingTitle => 'Your bot is waiting for you';

  @override
  String get notificationPendingApprovalBody =>
      'A step needs your approval. Tap to review it.';

  @override
  String get notificationPendingClarifyBody =>
      'Your bot has a question. Tap to answer it.';

  @override
  String get runsTitle => 'Tasks';

  @override
  String get runsEmptyTitle => 'No tasks yet';

  @override
  String get runsEmptyMessage =>
      'Start a task and your bot works on it in the background.';

  @override
  String get runsLoading => 'Loading tasks…';

  @override
  String get runsErrorTitle => 'Could not load tasks';

  @override
  String get runsUnavailableTitle => 'Tasks are not available';

  @override
  String get runsUnavailableMessage => 'This server cannot run tasks.';

  @override
  String get runsOffline =>
      'You are offline. Tasks you start are sent when you are back online.';

  @override
  String get runsStart => 'Run as task';

  @override
  String get runsStartHint => 'What should your bot do?';

  @override
  String get runsStartSend => 'Start';

  @override
  String get runStatusRunning => 'Running';

  @override
  String get runStatusWaiting => 'Waiting for you';

  @override
  String get runStatusCompleted => 'Done';

  @override
  String get runStatusFailed => 'Failed';

  @override
  String get runStatusStopped => 'Stopped';

  @override
  String get runStatusLost => 'Lost';

  @override
  String get runStatusBusyQueued => 'Busy, queued';

  @override
  String get runStatusQueued => 'Queued';

  @override
  String get runStopping => 'Stopping…';

  @override
  String get runStop => 'Stop';

  @override
  String get runStepsEmpty => 'No steps yet';

  @override
  String get runStepsMissed => 'Some steps happened while you were away';
}
