import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// The app's name, shown in the task switcher and the home screen's app bar.
  ///
  /// In en, this message translates to:
  /// **'botbotbot'**
  String get appTitle;

  /// Home screen, before the app is paired with a companion server.
  ///
  /// In en, this message translates to:
  /// **'No bot yet'**
  String get homeEmptyTitle;

  /// Home screen empty state, under homeEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Pair this phone with your server to talk to your bots.'**
  String get homeEmptyMessage;

  /// Button on the home screen that opens pairing.
  ///
  /// In en, this message translates to:
  /// **'Pair with your server'**
  String get homePairButton;

  /// App bar title of the pairing screen.
  ///
  /// In en, this message translates to:
  /// **'Pair'**
  String get pairingTitle;

  /// Pairing screen tab: pair by scanning the QR code.
  ///
  /// In en, this message translates to:
  /// **'Scan QR code'**
  String get pairingTabScan;

  /// Pairing screen tab: pair by typing or pasting the server address and code.
  ///
  /// In en, this message translates to:
  /// **'Enter code'**
  String get pairingTabEnter;

  /// Button under the camera view after a scanned code was refused.
  ///
  /// In en, this message translates to:
  /// **'Scan again'**
  String get pairingScanAgain;

  /// Hint under the camera view on the pairing screen.
  ///
  /// In en, this message translates to:
  /// **'Point the camera at the QR code your server shows when you run the pair command.'**
  String get pairingScanHint;

  /// Shown instead of the camera view when the camera cannot be opened.
  ///
  /// In en, this message translates to:
  /// **'The camera is not available. Allow camera access, or enter the code by hand.'**
  String get pairingCameraUnavailable;

  /// Field label: the companion server's web address. It also accepts the whole pairing link.
  ///
  /// In en, this message translates to:
  /// **'Server address'**
  String get pairingUrlLabel;

  /// Field label: the one-time pairing code.
  ///
  /// In en, this message translates to:
  /// **'Pairing code'**
  String get pairingCodeLabel;

  /// Field label: the name this phone gets in the server's device list.
  ///
  /// In en, this message translates to:
  /// **'Name of this phone'**
  String get pairingDeviceNameLabel;

  /// The name suggested for this phone in the server's device list.
  ///
  /// In en, this message translates to:
  /// **'My phone'**
  String get pairingDefaultDeviceName;

  /// Button that pairs with the entered address and code.
  ///
  /// In en, this message translates to:
  /// **'Pair'**
  String get pairingSubmit;

  /// Shown while pairing is in progress.
  ///
  /// In en, this message translates to:
  /// **'Pairing…'**
  String get pairingWorking;

  /// Error under the form when the address or code is empty or not an address.
  ///
  /// In en, this message translates to:
  /// **'Enter the server address and the pairing code.'**
  String get pairingInvalidInput;

  /// Error after scanning a QR code that is not a pairing link.
  ///
  /// In en, this message translates to:
  /// **'That QR code is not a botbotbot pairing code.'**
  String get pairingInvalidQr;

  /// Pairing error: the server does not know the code.
  ///
  /// In en, this message translates to:
  /// **'That code is not right. Check it and try again.'**
  String get pairingErrorCodeInvalid;

  /// Pairing error: the code was already redeemed.
  ///
  /// In en, this message translates to:
  /// **'That code was already used. Ask your server for a new one.'**
  String get pairingErrorCodeUsed;

  /// Pairing error: the code is too old.
  ///
  /// In en, this message translates to:
  /// **'That code has expired. Ask your server for a new one.'**
  String get pairingErrorCodeExpired;

  /// Pairing error: the server is rate limiting pairing attempts.
  ///
  /// In en, this message translates to:
  /// **'Too many tries. Wait a minute and try again.'**
  String get pairingErrorBusy;

  /// Pairing error: the server did not answer properly.
  ///
  /// In en, this message translates to:
  /// **'Could not reach the server. Check the address and try again.'**
  String get pairingErrorUnreachable;

  /// Banner on the pairing screen after the server revoked this phone.
  ///
  /// In en, this message translates to:
  /// **'This phone was removed'**
  String get pairingRevokedTitle;

  /// Banner text under pairingRevokedTitle.
  ///
  /// In en, this message translates to:
  /// **'Pair again to keep using your bots.'**
  String get pairingRevokedMessage;

  /// Banner on the pairing screen after the server stopped accepting this phone's login.
  ///
  /// In en, this message translates to:
  /// **'You were signed out'**
  String get pairingSignedOutTitle;

  /// Banner text under pairingSignedOutTitle.
  ///
  /// In en, this message translates to:
  /// **'Pair again to continue.'**
  String get pairingSignedOutMessage;

  /// Title shown when the server needs a newer version of the app.
  ///
  /// In en, this message translates to:
  /// **'Update needed'**
  String get pairingUpdateTitle;

  /// Explains the update-needed state. minVersion is the oldest supported app version, or 'none'.
  ///
  /// In en, this message translates to:
  /// **'{minVersion, select, none{This server needs a newer version of the app. Update the app and pair again.} other{This server needs app version {minVersion} or newer. Update the app and pair again.}}'**
  String pairingUpdateMessage(String minVersion);

  /// Settings row label: the companion server this phone is paired with.
  ///
  /// In en, this message translates to:
  /// **'Server'**
  String get settingsServer;

  /// Settings row value when the phone is not paired.
  ///
  /// In en, this message translates to:
  /// **'Not paired'**
  String get settingsNoServer;

  /// Settings section title and screen title: phones paired with the server.
  ///
  /// In en, this message translates to:
  /// **'Devices'**
  String get settingsDevices;

  /// Marks this phone in the device list.
  ///
  /// In en, this message translates to:
  /// **'This phone'**
  String get devicesThisPhone;

  /// Marks a device the server no longer accepts.
  ///
  /// In en, this message translates to:
  /// **'Revoked'**
  String get devicesRevoked;

  /// A device that has not contacted the server yet.
  ///
  /// In en, this message translates to:
  /// **'Never seen'**
  String get devicesNeverSeen;

  /// When a device last contacted the server.
  ///
  /// In en, this message translates to:
  /// **'Last seen {when}'**
  String devicesLastSeen(DateTime when);

  /// Second line of a device row: its platform and when it was last seen.
  ///
  /// In en, this message translates to:
  /// **'{platform} · {seen}'**
  String devicesDeviceLine(String platform, String seen);

  /// Button and menu item that removes a device's access.
  ///
  /// In en, this message translates to:
  /// **'Revoke'**
  String get devicesRevoke;

  /// Confirm dialog title for revoking a device.
  ///
  /// In en, this message translates to:
  /// **'Revoke {name}?'**
  String devicesRevokeTitle(String name);

  /// Confirm dialog text for revoking another device.
  ///
  /// In en, this message translates to:
  /// **'It is signed out at once and has to pair again.'**
  String get devicesRevokeMessage;

  /// Confirm dialog text for revoking this phone itself.
  ///
  /// In en, this message translates to:
  /// **'This phone is signed out and goes back to pairing.'**
  String get devicesRevokeSelfMessage;

  /// Button that closes the revoke confirmation without revoking.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get devicesCancel;

  /// Message when revoking a device failed.
  ///
  /// In en, this message translates to:
  /// **'Could not revoke the device. Try again.'**
  String get devicesRevokeFailed;

  /// Empty state of the device list.
  ///
  /// In en, this message translates to:
  /// **'No devices'**
  String get devicesEmptyTitle;

  /// Empty state text of the device list.
  ///
  /// In en, this message translates to:
  /// **'Paired phones show up here.'**
  String get devicesEmptyMessage;

  /// App bar title of the settings screen, and the tooltip of the settings button.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// Settings row label: which build (flavor) of the app this is.
  ///
  /// In en, this message translates to:
  /// **'Build'**
  String get settingsBuild;

  /// Settings row label: how push notifications are delivered.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get settingsPush;

  /// Name of the app build (flavor) shown in settings.
  ///
  /// In en, this message translates to:
  /// **'{flavor, select, dev{Development} foss{Free software (F-Droid)} store{Store} other{Unknown}}'**
  String flavorName(String flavor);

  /// Whether this phone gets push notifications now, shown in settings.
  ///
  /// In en, this message translates to:
  /// **'{status, select, on{On} connecting{Connecting…} failed{Didn\'t connect, open to retry} off{Off} storeNotAvailable{Not available yet in this build} other{Unknown}}'**
  String pushStatus(String status);

  /// Shown while a screen loads.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get stateLoading;

  /// Title of a screen's error state.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get stateErrorTitle;

  /// Title of a screen's offline state.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline'**
  String get stateOfflineTitle;

  /// Message of a screen's offline state.
  ///
  /// In en, this message translates to:
  /// **'Changes are kept and sent when you\'re back online.'**
  String get stateOfflineMessage;

  /// Button that retries a failed load.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get stateRetry;

  /// Title shown when the app is asked to open a link it doesn't know.
  ///
  /// In en, this message translates to:
  /// **'Page not found'**
  String get notFoundTitle;

  /// Button on the page-not-found screen that returns to the home screen.
  ///
  /// In en, this message translates to:
  /// **'Go home'**
  String get notFoundHome;

  /// Name of the Android notification channel for approvals and clarify questions, shown in system settings.
  ///
  /// In en, this message translates to:
  /// **'Approvals and questions'**
  String get notificationChannelApprovals;

  /// Title of a notification posted by background sync for a pending approval or question. Generic on purpose: it can show on the lock screen.
  ///
  /// In en, this message translates to:
  /// **'Your bot is waiting for you'**
  String get notificationPendingTitle;

  /// Body of a background-sync notification for a pending approval. It has no buttons; tapping opens the approval card.
  ///
  /// In en, this message translates to:
  /// **'A step needs your approval. Tap to review it.'**
  String get notificationPendingApprovalBody;

  /// Body of a background-sync notification for a pending clarify question. Tapping opens the question card.
  ///
  /// In en, this message translates to:
  /// **'Your bot has a question. Tap to answer it.'**
  String get notificationPendingClarifyBody;

  /// Body of a push notification for a failed run. Generic: it can show on the lock screen.
  ///
  /// In en, this message translates to:
  /// **'A task did not finish. Tap to see what happened.'**
  String get notificationFailureBody;

  /// Name of the Android notification channel for messages the bot sends on its own (scheduled jobs, reminders), shown in system settings.
  ///
  /// In en, this message translates to:
  /// **'Messages from your bot'**
  String get notificationChannelMessages;

  /// Title of the notification for a message the bot sent on its own, such as a scheduled brief. Generic on purpose: it can show on the lock screen.
  ///
  /// In en, this message translates to:
  /// **'Your bot sent you a message'**
  String get notificationMessageTitle;

  /// Body of the notification for a message the bot sent on its own. Tapping opens the chat, where the message is shown.
  ///
  /// In en, this message translates to:
  /// **'Tap to read it in the chat.'**
  String get notificationMessageBody;

  /// Title of the test notification sent from push setup.
  ///
  /// In en, this message translates to:
  /// **'Push works'**
  String get notificationTestTitle;

  /// Body of the test notification sent from push setup.
  ///
  /// In en, this message translates to:
  /// **'This phone gets notifications from your server.'**
  String get notificationTestBody;

  /// Button on an approval notification: allow this one step.
  ///
  /// In en, this message translates to:
  /// **'Allow once'**
  String get notificationActionAllowOnce;

  /// Button on an approval notification: refuse this step.
  ///
  /// In en, this message translates to:
  /// **'Deny'**
  String get notificationActionDeny;

  /// Replaces an approval notification after Allow once went through.
  ///
  /// In en, this message translates to:
  /// **'Allowed once'**
  String get notificationOutcomeAllowed;

  /// Replaces an approval notification after Deny went through.
  ///
  /// In en, this message translates to:
  /// **'Denied'**
  String get notificationOutcomeDenied;

  /// Replaces an approval notification when the step was already answered somewhere else.
  ///
  /// In en, this message translates to:
  /// **'Already answered'**
  String get notificationOutcomeAlreadyAnswered;

  /// Replaces an approval notification when the button no longer works.
  ///
  /// In en, this message translates to:
  /// **'Expired: open to retry'**
  String get notificationOutcomeExpired;

  /// Replaces an approval notification when the button press could not reach the server. It is not retried later.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach your server. Tap to open'**
  String get notificationOutcomeUnreachable;

  /// Title of the push setup screen shown after pairing and from settings.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get pushSetupTitle;

  /// Explains push setup.
  ///
  /// In en, this message translates to:
  /// **'Get a notification when your bot needs you, even when the app is closed. This uses the ntfy app on your phone and your own server. Nothing goes through anyone else.'**
  String get pushSetupIntro;

  /// Checklist step 1 of push setup.
  ///
  /// In en, this message translates to:
  /// **'Install the ntfy app'**
  String get pushSetupStepInstall;

  /// Shown when no UnifiedPush distributor is installed.
  ///
  /// In en, this message translates to:
  /// **'No ntfy app found. Install ntfy from F-Droid or Google Play, then come back.'**
  String get pushSetupStepInstallMissing;

  /// Shown when a distributor app is installed.
  ///
  /// In en, this message translates to:
  /// **'Found: {name}'**
  String pushSetupStepInstallFound(String name);

  /// Checklist step 2 of push setup.
  ///
  /// In en, this message translates to:
  /// **'Log in to your server in ntfy'**
  String get pushSetupStepLogin;

  /// How to give the ntfy app its login. The login never passes through this app.
  ///
  /// In en, this message translates to:
  /// **'In ntfy, open Settings, Manage users, and add this server with the username and password you got when you added this phone on your server.'**
  String get pushSetupStepLoginBody;

  /// The push server address to type into ntfy.
  ///
  /// In en, this message translates to:
  /// **'Server: {url}'**
  String pushSetupServer(String url);

  /// Checklist step 3 of push setup.
  ///
  /// In en, this message translates to:
  /// **'Turn on notifications'**
  String get pushSetupStepRegister;

  /// Button that registers this phone for push.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get pushSetupTurnOn;

  /// Shown when this phone is registered for push.
  ///
  /// In en, this message translates to:
  /// **'Turned on'**
  String get pushSetupRegistered;

  /// Shown when registering for push failed.
  ///
  /// In en, this message translates to:
  /// **'Could not turn on. Check the ntfy login and try again.'**
  String get pushSetupRegisterFailed;

  /// Checklist step 4 of push setup.
  ///
  /// In en, this message translates to:
  /// **'Send a test notification'**
  String get pushSetupStepTest;

  /// Button that asks the server to send a test push.
  ///
  /// In en, this message translates to:
  /// **'Send test'**
  String get pushSetupSendTest;

  /// Shown while waiting for the test push.
  ///
  /// In en, this message translates to:
  /// **'Waiting for it to arrive...'**
  String get pushSetupTestWaiting;

  /// Shown when the test push arrived.
  ///
  /// In en, this message translates to:
  /// **'Test notification received'**
  String get pushSetupTestReceived;

  /// Shown when the test push did not arrive in time.
  ///
  /// In en, this message translates to:
  /// **'It did not arrive. Check the ntfy login and try again.'**
  String get pushSetupTestTimedOut;

  /// Shown when the server refused to send the test push.
  ///
  /// In en, this message translates to:
  /// **'The server could not send it. Turn on notifications first.'**
  String get pushSetupTestFailed;

  /// Button that leaves push setup after the test arrived.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get pushSetupDone;

  /// Button that leaves push setup without finishing.
  ///
  /// In en, this message translates to:
  /// **'Do this later'**
  String get pushSetupSkip;

  /// Shown in the store build, which has no push in phase 1.
  ///
  /// In en, this message translates to:
  /// **'Push is not available in this build yet.'**
  String get pushSetupNotAvailable;

  /// Title of the inbox screen: approvals, questions and failures waiting for the user.
  ///
  /// In en, this message translates to:
  /// **'Inbox'**
  String get inboxTitle;

  /// Inbox error state title.
  ///
  /// In en, this message translates to:
  /// **'Could not load the inbox'**
  String get inboxErrorTitle;

  /// Shown when an inbox card is opened (for example from a notification) but no longer exists.
  ///
  /// In en, this message translates to:
  /// **'This request is gone.'**
  String get inboxItemNotFound;

  /// Snackbar after Retry on an expired approval failed.
  ///
  /// In en, this message translates to:
  /// **'Could not ask again. Try again in a moment.'**
  String get inboxRetryFailed;

  /// Heading of an approval card.
  ///
  /// In en, this message translates to:
  /// **'Approval needed'**
  String get approvalHeading;

  /// Warning title on an approval card for a risky action.
  ///
  /// In en, this message translates to:
  /// **'High risk'**
  String get approvalHighRiskTitle;

  /// Warning text on a high-risk approval card.
  ///
  /// In en, this message translates to:
  /// **'This action can change or delete things. Check it before you allow it.'**
  String get approvalHighRiskMessage;

  /// Button: allow this one action.
  ///
  /// In en, this message translates to:
  /// **'Allow once'**
  String get approvalAllowOnce;

  /// Button: allow this kind of action from now on (asks to confirm).
  ///
  /// In en, this message translates to:
  /// **'Always allow'**
  String get approvalAlwaysAllow;

  /// Button: refuse the action.
  ///
  /// In en, this message translates to:
  /// **'Deny'**
  String get approvalDeny;

  /// State of a request nobody answered in time.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get approvalExpired;

  /// Button on an expired request: ask the bot again.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get approvalRetry;

  /// Explanation on a request the phone has no way to answer.
  ///
  /// In en, this message translates to:
  /// **'This request cannot be answered from your phone. You can run it as a task instead.'**
  String get approvalUnanswerable;

  /// Button on an unanswerable request: start the request as a task.
  ///
  /// In en, this message translates to:
  /// **'Run as task'**
  String get approvalRunAsTask;

  /// Title of the confirm dialog for Always allow.
  ///
  /// In en, this message translates to:
  /// **'Always allow this?'**
  String get approvalAlwaysConfirmTitle;

  /// Body of the Always allow confirm dialog. Must say it creates a lasting rule.
  ///
  /// In en, this message translates to:
  /// **'This creates a lasting rule: your bot will not ask again for this kind of action.'**
  String get approvalAlwaysConfirmBody;

  /// Confirm button of the Always allow dialog.
  ///
  /// In en, this message translates to:
  /// **'Create rule'**
  String get approvalAlwaysConfirmAction;

  /// Cancel button of a dialog.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// Visible countdown on an approval, time is minutes:seconds, for example 4:59.
  ///
  /// In en, this message translates to:
  /// **'Expires in {time}'**
  String approvalCountdown(String time);

  /// What a screen reader says about the time left, in whole minutes so it does not change every second.
  ///
  /// In en, this message translates to:
  /// **'{minutes, plural, =0{Expires in less than a minute} =1{Expires in about 1 minute} other{Expires in about {minutes} minutes}}'**
  String approvalCountdownSemantics(int minutes);

  /// Outcome shown on an approval that was allowed once.
  ///
  /// In en, this message translates to:
  /// **'Allowed once'**
  String get approvalResolvedOnce;

  /// Outcome shown on an approval that was allowed for the session.
  ///
  /// In en, this message translates to:
  /// **'Allowed for this session'**
  String get approvalResolvedSession;

  /// Outcome shown on an approval that was always allowed.
  ///
  /// In en, this message translates to:
  /// **'Always allowed'**
  String get approvalResolvedAlways;

  /// Outcome shown on a denied approval.
  ///
  /// In en, this message translates to:
  /// **'Denied'**
  String get approvalResolvedDeny;

  /// Outcome shown on a request answered somewhere else (another device, or on the server).
  ///
  /// In en, this message translates to:
  /// **'Answered'**
  String get approvalResolvedElsewhere;

  /// Outcome shown on an expired request that was replaced by a new one.
  ///
  /// In en, this message translates to:
  /// **'Asked again'**
  String get approvalSuperseded;

  /// Heading of a clarify card.
  ///
  /// In en, this message translates to:
  /// **'Question from your bot'**
  String get clarifyHeading;

  /// Label of the free-text reply field on a clarify card.
  ///
  /// In en, this message translates to:
  /// **'Your reply'**
  String get clarifyReplyHint;

  /// Button that sends the typed reply.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get clarifySend;

  /// Outcome shown on an answered question.
  ///
  /// In en, this message translates to:
  /// **'You answered: {answer}'**
  String clarifyResolved(String answer);

  /// Heading of a failure card in the inbox.
  ///
  /// In en, this message translates to:
  /// **'Something failed'**
  String get failureHeading;

  /// Button that removes a failure from the inbox.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get failureDismiss;

  /// Outcome shown on a failure that was dismissed.
  ///
  /// In en, this message translates to:
  /// **'Dismissed'**
  String get failureDismissed;

  /// Label of an approval's command input.
  ///
  /// In en, this message translates to:
  /// **'Command'**
  String get approvalInputCommand;

  /// Title of an approval card when Hermes gave no reason and its summary only repeats the command shown below.
  ///
  /// In en, this message translates to:
  /// **'Run this command?'**
  String get approvalCommandTitle;

  /// Label of an approval's description input (the reason Hermes gives).
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get approvalInputDescription;

  /// Chat screen, while the bot and its main thread load.
  ///
  /// In en, this message translates to:
  /// **'Opening your chat…'**
  String get chatLoading;

  /// Chat screen, when loading the bot or thread failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open the chat'**
  String get chatErrorTitle;

  /// Chat error state, under chatErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong talking to your server. Try again.'**
  String get chatErrorMessage;

  /// Chat screen, when the server lists no bots.
  ///
  /// In en, this message translates to:
  /// **'No bot on this server'**
  String get chatNoBotTitle;

  /// Chat empty state, under chatNoBotTitle.
  ///
  /// In en, this message translates to:
  /// **'Set up a bot on your server, then come back.'**
  String get chatNoBotMessage;

  /// Button on the chat error and offline states.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get chatRetry;

  /// Hint in the message field. bot is the bot name.
  ///
  /// In en, this message translates to:
  /// **'Message {bot}'**
  String chatComposerHint(String bot);

  /// Tooltip of the send button in the chat composer.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get chatSend;

  /// The bots first message in a new thread. bot is the bot name.
  ///
  /// In en, this message translates to:
  /// **'Hi, I\'m {bot}. What can I help you with?'**
  String chatGreeting(String bot);

  /// Sent to the bot on first run, so it introduces itself. Not shown as a message of the user.
  ///
  /// In en, this message translates to:
  /// **'Please introduce yourself in one or two sentences and tell me what you can help me with.'**
  String get chatIntroPrompt;

  /// Starter chip on first run.
  ///
  /// In en, this message translates to:
  /// **'Morning brief'**
  String get chatChipMorning;

  /// Message sent by the morning brief starter chip.
  ///
  /// In en, this message translates to:
  /// **'Give me a brief for this morning: what I should know and do today.'**
  String get chatPromptMorning;

  /// Starter chip on first run.
  ///
  /// In en, this message translates to:
  /// **'Sort my inbox'**
  String get chatChipInbox;

  /// Message sent by the inbox sort starter chip.
  ///
  /// In en, this message translates to:
  /// **'Help me sort my inbox: what needs a reply, what can wait?'**
  String get chatPromptInbox;

  /// Starter chip on first run.
  ///
  /// In en, this message translates to:
  /// **'Research a topic'**
  String get chatChipResearch;

  /// Message sent by the research starter chip.
  ///
  /// In en, this message translates to:
  /// **'I\'d like you to research a topic for me. Ask me what it is, then run it as a task.'**
  String get chatPromptResearch;

  /// Under a message of the user that could not be sent.
  ///
  /// In en, this message translates to:
  /// **'Not sent. Tap to try again.'**
  String get chatMessageFailed;

  /// Under a message of the user that is queued or being sent.
  ///
  /// In en, this message translates to:
  /// **'Sending…'**
  String get chatMessageSending;

  /// Under a bot reply that was cut off.
  ///
  /// In en, this message translates to:
  /// **'This reply was interrupted.'**
  String get chatReplyInterrupted;

  /// Placeholder bubble while the bot has not written anything yet.
  ///
  /// In en, this message translates to:
  /// **'Working…'**
  String get chatWorking;

  /// The collapsed activity row while the bot is thinking.
  ///
  /// In en, this message translates to:
  /// **'Thinking…'**
  String get chatActivityThinking;

  /// The collapsed activity row while a tool runs; tool is a short action like "Searching the web".
  ///
  /// In en, this message translates to:
  /// **'{tool}…'**
  String chatActivityUsing(String tool);

  /// The collapsed activity row after a turn that included thinking.
  ///
  /// In en, this message translates to:
  /// **'Thought for {seconds}s'**
  String chatActivityThought(int seconds);

  /// The collapsed activity row after a turn with tools but no visible thinking.
  ///
  /// In en, this message translates to:
  /// **'Worked for {seconds}s'**
  String chatActivityWorked(int seconds);

  /// How many tool steps a turn used, after the duration in the activity row.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 step} other{{count} steps}}'**
  String chatActivityTools(int count);

  /// Accessibility label of the collapsed activity row.
  ///
  /// In en, this message translates to:
  /// **'Show thinking and steps'**
  String get chatActivityShow;

  /// Under a streamed thought preview in the expanded activity.
  ///
  /// In en, this message translates to:
  /// **'Partial: the rest arrives when the reply is done.'**
  String get chatActivityPreview;

  /// Next to a tool step that failed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get chatActivityFailed;

  /// Button under a reply that copies it.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get chatCopy;

  /// Snackbar after copying a reply.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get chatCopied;

  /// Label on a message the bot sent by itself (a scheduled job or reminder), with the time.
  ///
  /// In en, this message translates to:
  /// **'Sent on its own · {time}'**
  String chatScheduledLabel(String time);

  /// Small label above a pending request row.
  ///
  /// In en, this message translates to:
  /// **'Waiting on you'**
  String get chatRequestWaiting;

  /// Accessibility hint of a pending request row: opens it.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get chatRequestOpen;

  /// A finished tool step, by Hermes tool name; fallback is the tool name made readable.
  ///
  /// In en, this message translates to:
  /// **'{tool, select, terminal{Ran a command} web_search{Searched the web} web_extract{Read a web page} browser{Browsed the web} read_file{Read a file} write_file{Wrote a file} patch{Edited a file} search_files{Searched files} execute_code{Ran code} memory{Updated memory} todo{Updated the plan} skill_view{Checked a skill} skills_list{Checked skills} skill_manage{Updated a skill} cronjob_manage{Updated a task} cronjob{Updated a task} send_message{Sent a message} delegate_task{Asked a helper} vision_analyze{Looked at an image} clarify{Asked you} tool_describe{Looked up a tool} other{{fallback}}}'**
  String toolLabel(String tool, String fallback);

  /// A tool step in progress, by Hermes tool name.
  ///
  /// In en, this message translates to:
  /// **'{tool, select, terminal{Running a command} web_search{Searching the web} web_extract{Reading a web page} browser{Browsing the web} read_file{Reading a file} write_file{Writing a file} patch{Editing a file} search_files{Searching files} execute_code{Running code} memory{Updating memory} todo{Planning} skill_view{Checking a skill} skills_list{Checking skills} skill_manage{Updating a skill} cronjob_manage{Updating a task} cronjob{Updating a task} send_message{Sending a message} delegate_task{Asking a helper} vision_analyze{Looking at an image} clarify{Asking you} tool_describe{Looking up a tool} other{Using {fallback}}}'**
  String toolLabelLive(String tool, String fallback);

  /// Title of the approval sheet.
  ///
  /// In en, this message translates to:
  /// **'Run this command?'**
  String get approvalSheetTitle;

  /// Under the approval sheet title.
  ///
  /// In en, this message translates to:
  /// **'{bot} is waiting · expires in {minutes} min'**
  String approvalSheetWaiting(String bot, int minutes);

  /// Under the approval sheet title when the request does not expire.
  ///
  /// In en, this message translates to:
  /// **'{bot} is waiting'**
  String approvalSheetWaitingNoExpiry(String bot);

  /// Warning line on a high-risk approval.
  ///
  /// In en, this message translates to:
  /// **'This can change or delete things, and can\'t be undone.'**
  String get approvalSheetRisk;

  /// Explains where an approved command runs.
  ///
  /// In en, this message translates to:
  /// **'Runs on your server, in {bot}\'s sandbox.'**
  String approvalSheetWhere(String bot);

  /// Under the onboarding progress bar.
  ///
  /// In en, this message translates to:
  /// **'Connect · Notifications · Say hi'**
  String get onboardingSteps;

  /// Accessibility label of the onboarding progress bar.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of 3'**
  String onboardingStep(int step);

  /// Big heading of the pairing screen.
  ///
  /// In en, this message translates to:
  /// **'Meet your bot'**
  String get pairingHeadline;

  /// Under the pairing heading; command is a shell command shown in code style.
  ///
  /// In en, this message translates to:
  /// **'botbotbot talks to Hermes on your own server. Run {command} there and scan the code it shows.'**
  String pairingIntro(String command);

  /// Footer of the pairing screen.
  ///
  /// In en, this message translates to:
  /// **'Your messages go only to your server, over Tailscale.'**
  String get pairingPrivacy;

  /// Under the camera viewfinder.
  ///
  /// In en, this message translates to:
  /// **'Looking for a code…'**
  String get pairingLooking;

  /// Button switching pairing from the camera to typing.
  ///
  /// In en, this message translates to:
  /// **'Type the code instead'**
  String get pairingTypeInstead;

  /// Button switching pairing from typing to the camera.
  ///
  /// In en, this message translates to:
  /// **'Scan a code instead'**
  String get pairingScanInstead;

  /// Error state when the companion has no Hermes management (HERMES_DASHBOARD_TOKEN unset).
  ///
  /// In en, this message translates to:
  /// **'Management is off on this machine'**
  String get stateManagementOffTitle;

  /// Under stateManagementOffTitle: how to turn management on. HERMES_DASHBOARD_TOKEN and .env are literal.
  ///
  /// In en, this message translates to:
  /// **'Set HERMES_DASHBOARD_TOKEN in the server\'s .env and restart the stack to make bots, tasks and settings here.'**
  String get stateManagementOffMessage;

  /// Bottom navigation tab: the list of bots and rooms.
  ///
  /// In en, this message translates to:
  /// **'Chats'**
  String get navChats;

  /// Bottom navigation tab: what runs now, next and lately.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get navActivity;

  /// Bottom navigation tab: settings and machine control.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// Loading state of the task screens.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get tasksLoading;

  /// Tooltip: closes the new-task screen without saving.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get tasksClose;

  /// Title of the screen that makes a task.
  ///
  /// In en, this message translates to:
  /// **'New task'**
  String get tasksNewTitle;

  /// Title of the screen that changes a task.
  ///
  /// In en, this message translates to:
  /// **'Edit task'**
  String get tasksEditTitle;

  /// Header of the new-task screen, before the bot's face and name: 'for [face] Scout'.
  ///
  /// In en, this message translates to:
  /// **'for'**
  String get tasksFor;

  /// Label of the task's instructions field.
  ///
  /// In en, this message translates to:
  /// **'What should {bot} do?'**
  String tasksPromptLabel(String bot);

  /// Help under the task's instructions field.
  ///
  /// In en, this message translates to:
  /// **'Each run starts fresh, so write it to stand alone.'**
  String get tasksPromptHelp;

  /// Label of the task's name field.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get tasksNameLabel;

  /// Hint in the empty name field.
  ///
  /// In en, this message translates to:
  /// **'Optional: the start of the task is used'**
  String get tasksNameHint;

  /// Label of the schedule section.
  ///
  /// In en, this message translates to:
  /// **'When'**
  String get tasksWhen;

  /// Schedule choice: the task runs one time.
  ///
  /// In en, this message translates to:
  /// **'Once'**
  String get tasksOnce;

  /// Schedule choice: the task runs again and again.
  ///
  /// In en, this message translates to:
  /// **'Repeating'**
  String get tasksRepeating;

  /// Repeat preset: every N hours.
  ///
  /// In en, this message translates to:
  /// **'Every few hours'**
  String get tasksPresetHours;

  /// Repeat preset: daily at a time.
  ///
  /// In en, this message translates to:
  /// **'Every day'**
  String get tasksPresetDaily;

  /// Repeat preset: Monday to Friday at a time.
  ///
  /// In en, this message translates to:
  /// **'Weekdays'**
  String get tasksPresetWeekdays;

  /// Repeat preset: one day a week at a time.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get tasksPresetWeekly;

  /// Repeat preset: type a cron expression or schedule.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get tasksPresetCustom;

  /// The chosen interval of the 'every few hours' preset.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Every hour} other{Every {count} hours}}'**
  String tasksEveryHours(int count);

  /// Tooltip: lengthens the interval by an hour.
  ///
  /// In en, this message translates to:
  /// **'Less often'**
  String get tasksLessOften;

  /// Tooltip: shortens the interval by an hour.
  ///
  /// In en, this message translates to:
  /// **'More often'**
  String get tasksMoreOften;

  /// Screen-reader label of the time card; tapping it picks a time.
  ///
  /// In en, this message translates to:
  /// **'Change the time'**
  String get tasksPickTime;

  /// Example in the empty custom schedule field (a cron expression; keep as is).
  ///
  /// In en, this message translates to:
  /// **'0 8 * * 1'**
  String get tasksCustomHint;

  /// Help under the custom schedule field. "every 30m" is literal Hermes syntax.
  ///
  /// In en, this message translates to:
  /// **'A cron expression, or for example \"every 30m\"'**
  String get tasksCustomHelp;

  /// One-time schedule choice: run after this many minutes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{In 1 minute} other{In {count} minutes}}'**
  String tasksInMinutes(int count);

  /// One-time schedule choice: run after this many hours.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{In 1 hour} other{In {count} hours}}'**
  String tasksInHours(int count);

  /// One-time schedule choice: pick a day and time.
  ///
  /// In en, this message translates to:
  /// **'At a time…'**
  String get tasksOnceAt;

  /// Shown before a one-time moment is picked.
  ///
  /// In en, this message translates to:
  /// **'Pick a day and time'**
  String get tasksOncePick;

  /// Row and dialog title: the zone the schedule's times are in.
  ///
  /// In en, this message translates to:
  /// **'Time zone'**
  String get tasksTimeZone;

  /// Time zone row value when the task uses the machine's own zone.
  ///
  /// In en, this message translates to:
  /// **'The machine\'s'**
  String get tasksTimeZoneMachine;

  /// Help in the time zone dialog. Europe/Paris is a literal example.
  ///
  /// In en, this message translates to:
  /// **'A zone like Europe/Paris. Leave empty for the machine\'s.'**
  String get tasksTimeZoneHelp;

  /// Label: where the task's results go.
  ///
  /// In en, this message translates to:
  /// **'Report to'**
  String get tasksReportTo;

  /// Report choice: results in the task's own thread.
  ///
  /// In en, this message translates to:
  /// **'Its own thread'**
  String get tasksReportThread;

  /// Note next to the recommended choice.
  ///
  /// In en, this message translates to:
  /// **'Recommended'**
  String get tasksRecommended;

  /// Report choice: results in the bot's main chat.
  ///
  /// In en, this message translates to:
  /// **'{bot}\'s Bot Chat'**
  String tasksReportChat(String bot);

  /// Label: when a push is sent for a run.
  ///
  /// In en, this message translates to:
  /// **'Notify me'**
  String get tasksNotify;

  /// Notify choice: only when the run found something new.
  ///
  /// In en, this message translates to:
  /// **'Only on changes'**
  String get tasksNotifyChanges;

  /// Notify choice: after every run.
  ///
  /// In en, this message translates to:
  /// **'Every run'**
  String get tasksNotifyAlways;

  /// Notify choice: no pushes.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get tasksNotifyNever;

  /// Row: the model the task runs on.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get tasksModel;

  /// Model row value when the task uses the bot's model.
  ///
  /// In en, this message translates to:
  /// **'Follows {bot}'**
  String tasksModelFollows(String bot);

  /// Model picker choice: use the bot's model.
  ///
  /// In en, this message translates to:
  /// **'Follow {bot}\'s model'**
  String tasksModelFollow(String bot);

  /// Heading of the model picker.
  ///
  /// In en, this message translates to:
  /// **'Model for this task'**
  String get tasksModelSheetTitle;

  /// Toggle on the new-task screen: start a first run as soon as it is saved.
  ///
  /// In en, this message translates to:
  /// **'Run once now'**
  String get tasksRunOnceNow;

  /// Button: saves the task.
  ///
  /// In en, this message translates to:
  /// **'Save task'**
  String get tasksSave;

  /// Shown when saving fails without a reason from the server.
  ///
  /// In en, this message translates to:
  /// **'Could not save the task. Try again.'**
  String get tasksSaveFailed;

  /// A day label.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get tasksToday;

  /// A day label.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get tasksYesterday;

  /// A day label.
  ///
  /// In en, this message translates to:
  /// **'Tomorrow'**
  String get tasksTomorrow;

  /// A day and a time, e.g. 'Today 18:00' or 'Sat 8:00'.
  ///
  /// In en, this message translates to:
  /// **'{day} {time}'**
  String tasksDayTime(String day, String time);

  /// Under the chosen time.
  ///
  /// In en, this message translates to:
  /// **'Next run today'**
  String get tasksNextRunToday;

  /// Under the chosen time.
  ///
  /// In en, this message translates to:
  /// **'Next run tomorrow'**
  String get tasksNextRunTomorrow;

  /// Under the chosen time; day is a weekday or a date.
  ///
  /// In en, this message translates to:
  /// **'Next run {day}'**
  String tasksNextRunOn(String day);

  /// On a task's thread.
  ///
  /// In en, this message translates to:
  /// **'Next run today at {time}'**
  String tasksNextRunTodayAt(String time);

  /// On a task's thread.
  ///
  /// In en, this message translates to:
  /// **'Next run tomorrow at {time}'**
  String tasksNextRunTomorrowAt(String time);

  /// On a task's thread; day is a weekday or a date.
  ///
  /// In en, this message translates to:
  /// **'Next run {day} at {time}'**
  String tasksNextRunOnAt(String day, String time);

  /// A run's length in seconds.
  ///
  /// In en, this message translates to:
  /// **'{count} s'**
  String tasksDurationSeconds(int count);

  /// A run's length in minutes.
  ///
  /// In en, this message translates to:
  /// **'{count} min'**
  String tasksDurationMinutes(int count);

  /// A run's length in hours and minutes.
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min'**
  String tasksDurationHours(int hours, int minutes);

  /// How often a task runs: one time, at when.
  ///
  /// In en, this message translates to:
  /// **'once, {when}'**
  String tasksScheduleOnce(String when);

  /// How often a task runs.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{every hour} other{every {count} hours}}'**
  String tasksScheduleHours(int count);

  /// How often a task runs.
  ///
  /// In en, this message translates to:
  /// **'every day at {time}'**
  String tasksScheduleDaily(String time);

  /// How often a task runs.
  ///
  /// In en, this message translates to:
  /// **'weekdays at {time}'**
  String tasksScheduleWeekdays(String time);

  /// How often a task runs; day is a weekday name.
  ///
  /// In en, this message translates to:
  /// **'every {day} at {time}'**
  String tasksScheduleWeekly(String day, String time);

  /// Two facts on one line, e.g. 'Scout · every day at 8:00'.
  ///
  /// In en, this message translates to:
  /// **'{first} · {second}'**
  String tasksJoin(String first, String second);

  /// A run that is going on; time is when it started.
  ///
  /// In en, this message translates to:
  /// **'{time} · Running'**
  String tasksRunRunning(String time);

  /// A run that is going on, with its progress.
  ///
  /// In en, this message translates to:
  /// **'{time} · Step {step} of {steps}'**
  String tasksRunStep(String time, int step, int steps);

  /// A finished run and how long it took.
  ///
  /// In en, this message translates to:
  /// **'{time} · Done in {duration}'**
  String tasksRunDone(String time, String duration);

  /// A finished run of unknown length.
  ///
  /// In en, this message translates to:
  /// **'{time} · Done'**
  String tasksRunDoneShort(String time);

  /// A run that did not finish.
  ///
  /// In en, this message translates to:
  /// **'{time} · Failed'**
  String tasksRunFailed(String time);

  /// A failed run with no error from Hermes.
  ///
  /// In en, this message translates to:
  /// **'The run did not finish.'**
  String get tasksRunFailedNoError;

  /// A run that found nothing new, so nobody was told.
  ///
  /// In en, this message translates to:
  /// **'{time} · Nothing new'**
  String tasksRunSilent(String time);

  /// Under a silent run with no answer.
  ///
  /// In en, this message translates to:
  /// **'Nothing changed, so no ping.'**
  String get tasksRunSilentBody;

  /// Button on a failed run: runs the task again now.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get tasksRetry;

  /// Button: runs the task now.
  ///
  /// In en, this message translates to:
  /// **'Run now'**
  String get tasksRunNow;

  /// After Run now: the scheduler picks the run up on its next tick.
  ///
  /// In en, this message translates to:
  /// **'Starting within a minute.'**
  String get tasksRunQueued;

  /// Button: stops the task's schedule.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get tasksPause;

  /// Button: starts a paused task's schedule again.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get tasksResume;

  /// Button: opens the task's settings.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get tasksEdit;

  /// Tooltip of the task's menu.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get tasksMore;

  /// Menu item: deletes the task.
  ///
  /// In en, this message translates to:
  /// **'Delete task'**
  String get tasksDelete;

  /// Title of the delete confirmation.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String tasksDeleteTitle(String name);

  /// Body of the delete confirmation.
  ///
  /// In en, this message translates to:
  /// **'Its schedule stops for good. This can\'t be undone.'**
  String get tasksDeleteMessage;

  /// Confirms deleting the task.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get tasksDeleteConfirm;

  /// A task action failed without a reason from the server.
  ///
  /// In en, this message translates to:
  /// **'That didn\'t work. Try again.'**
  String get tasksActionFailed;

  /// A task that is running at the moment.
  ///
  /// In en, this message translates to:
  /// **'Running now'**
  String get tasksRunningNow;

  /// A task whose schedule is stopped.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get tasksPaused;

  /// How many times the task has run.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No runs yet} =1{1 run so far} other{{count} runs so far}}'**
  String tasksRunsSoFar(int count);

  /// Empty task thread.
  ///
  /// In en, this message translates to:
  /// **'No runs yet'**
  String get tasksNoRunsTitle;

  /// Empty task thread.
  ///
  /// In en, this message translates to:
  /// **'Run it now, or wait for its next run.'**
  String get tasksNoRunsMessage;

  /// Label above the conversation about the task.
  ///
  /// In en, this message translates to:
  /// **'Follow-up'**
  String get tasksFollowUp;

  /// Hint of the reply field on a task's thread.
  ///
  /// In en, this message translates to:
  /// **'Reply about this task'**
  String get tasksReplyHint;

  /// Tooltip of the send button.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get tasksSend;

  /// Starting the follow-up chat failed.
  ///
  /// In en, this message translates to:
  /// **'Could not start the conversation. Try again.'**
  String get tasksFollowUpFailed;

  /// Sent to the bot with the first reply about a task (no result yet). text is the user's reply.
  ///
  /// In en, this message translates to:
  /// **'About my task \"{name}\":\n\n{text}'**
  String tasksFollowUpPreamble(String name, String text);

  /// Sent to the bot with the first reply about a task. result is the latest run's answer; text is the user's reply.
  ///
  /// In en, this message translates to:
  /// **'About my task \"{name}\". Its latest result:\n{result}\n\n{text}'**
  String tasksFollowUpPreambleResult(String name, String result, String text);

  /// Loading state of the Activity tab.
  ///
  /// In en, this message translates to:
  /// **'Loading activity…'**
  String get tasksActivityLoading;

  /// Error state of the Activity tab.
  ///
  /// In en, this message translates to:
  /// **'Could not load activity'**
  String get tasksActivityErrorTitle;

  /// Empty Activity tab.
  ///
  /// In en, this message translates to:
  /// **'Nothing scheduled'**
  String get tasksActivityEmptyTitle;

  /// Empty Activity tab.
  ///
  /// In en, this message translates to:
  /// **'Give a bot a task from its chat. Its runs show up here.'**
  String get tasksActivityEmptyMessage;

  /// Activity section: approvals and questions waiting.
  ///
  /// In en, this message translates to:
  /// **'Needs you · {count}'**
  String tasksActivityNeedsYou(int count);

  /// Activity section: tasks running now.
  ///
  /// In en, this message translates to:
  /// **'Running · {count}'**
  String tasksActivityRunning(int count);

  /// Activity section: the next scheduled runs.
  ///
  /// In en, this message translates to:
  /// **'Up next'**
  String get tasksActivityUpNext;

  /// Activity section: runs that finished lately.
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get tasksActivityRecent;

  /// Progress of a running task.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {steps}'**
  String tasksActivityStep(int step, int steps);

  /// A task that started less than a minute ago.
  ///
  /// In en, this message translates to:
  /// **'Just started'**
  String get tasksActivityJustStarted;

  /// When a running task started.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Started 1 min ago} other{Started {count} min ago}}'**
  String tasksActivityStartedMinutes(int count);

  /// When a running task started.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Started 1 h ago} other{Started {count} h ago}}'**
  String tasksActivityStartedHours(int count);

  /// Status of a finished run.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get tasksActivityDone;

  /// Status of a run that did not finish.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get tasksActivityFailed;

  /// Status of a run that found nothing new.
  ///
  /// In en, this message translates to:
  /// **'Nothing new'**
  String get tasksActivityNothingNew;

  /// Push notification title for a task's result. Generic: shown on the lock screen.
  ///
  /// In en, this message translates to:
  /// **'A task has news'**
  String get tasksNotificationTitle;

  /// Push notification body for a task's result.
  ///
  /// In en, this message translates to:
  /// **'Tap to see the result.'**
  String get tasksNotificationBody;

  /// Button: closes a confirmation without doing anything.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get controlCancel;

  /// Button: saves a change (a key, config.yaml).
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get controlSave;

  /// Button: closes a result dialog.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get controlDone;

  /// Tooltip of a back arrow inside a sheet.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get controlBack;

  /// Tooltip of a button that copies a value to the clipboard.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get controlCopy;

  /// Snackbar after copying a value to the clipboard.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get controlCopied;

  /// Snackbar when a settings change failed without a reason from the server.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t make that change. Try again.'**
  String get controlChangeFailed;

  /// Short line where a section of a settings screen failed to load.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load this.'**
  String get controlLoadFailed;

  /// One item of a bulleted list (health check issues).
  ///
  /// In en, this message translates to:
  /// **'• {text}'**
  String controlBullet(String text);

  /// How many scheduled jobs (tasks) the machine has.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No jobs} =1{1 job} other{{count} jobs}}'**
  String controlJobs(int count);

  /// Button: restarts the Hermes gateway.
  ///
  /// In en, this message translates to:
  /// **'Restart'**
  String get controlRestart;

  /// Title of the dialog confirming a gateway restart.
  ///
  /// In en, this message translates to:
  /// **'Restart the gateway?'**
  String get controlRestartTitle;

  /// Body of the dialog confirming a gateway restart.
  ///
  /// In en, this message translates to:
  /// **'Bots finish what they are doing first, then the gateway restarts. Chats reconnect on their own.'**
  String get controlRestartMessage;

  /// Snackbar after the gateway restart was accepted.
  ///
  /// In en, this message translates to:
  /// **'Gateway restarting'**
  String get controlRestarting;

  /// Settings section: what the machine runs with.
  ///
  /// In en, this message translates to:
  /// **'Hermes'**
  String get controlSettingsHermes;

  /// Settings row and screen title: the default model and the providers.
  ///
  /// In en, this message translates to:
  /// **'Models and providers'**
  String get controlSettingsModels;

  /// Settings row: opens skills, plugins and MCP servers.
  ///
  /// In en, this message translates to:
  /// **'Skills, plugins and MCP'**
  String get controlSettingsSkills;

  /// Value of the skills row: how many skills are on for at least one bot.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{None on} =1{1 skill on} other{{count} skills on}}'**
  String controlSettingsSkillsOn(int count);

  /// Settings row: the messaging platforms and MCP servers the bots are connected to.
  ///
  /// In en, this message translates to:
  /// **'Connections'**
  String get controlSettingsConnections;

  /// Value of a settings row when there is nothing to list.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get controlSettingsNone;

  /// Settings row and section heading: the API keys kept on the machine.
  ///
  /// In en, this message translates to:
  /// **'API keys'**
  String get controlSettingsKeys;

  /// Value of the API keys row: how many keys are set.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{None stored} =1{1 stored} other{{count} stored}}'**
  String controlSettingsKeysStored(int count);

  /// Settings row: what bots remember, per bot.
  ///
  /// In en, this message translates to:
  /// **'Memory'**
  String get controlSettingsMemory;

  /// Value of the Memory row: memory is kept per bot.
  ///
  /// In en, this message translates to:
  /// **'Per bot'**
  String get controlSettingsMemoryValue;

  /// Settings row and screen title: the Hermes config file. A file name; do not translate.
  ///
  /// In en, this message translates to:
  /// **'config.yaml'**
  String get controlSettingsConfig;

  /// Value of the config.yaml row.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get controlSettingsConfigValue;

  /// Settings row: opens the machine screen.
  ///
  /// In en, this message translates to:
  /// **'Gateway and scheduler'**
  String get controlSettingsGateway;

  /// Settings section: settings of the app itself.
  ///
  /// In en, this message translates to:
  /// **'This app'**
  String get controlSettingsThisApp;

  /// Settings row and sheet title: theme and app lock.
  ///
  /// In en, this message translates to:
  /// **'Appearance and app lock'**
  String get controlSettingsAppearance;

  /// Settings section: which server and build this is.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get controlSettingsAbout;

  /// Action on the machine card in settings: opens the machines list.
  ///
  /// In en, this message translates to:
  /// **'Switch'**
  String get controlSettingsSwitch;

  /// Status line of the machine card: the machine answers; state is the gateway state from Hermes.
  ///
  /// In en, this message translates to:
  /// **'{state, select, running{Online · gateway running} stopped{Online · gateway stopped} starting{Online · gateway starting} other{Online · gateway {state}}}'**
  String controlSettingsMachineOnline(String state);

  /// Title of the sheet that picks a bot to see its memory.
  ///
  /// In en, this message translates to:
  /// **'Whose memory?'**
  String get controlMemoryPickTitle;

  /// Name of a theme choice.
  ///
  /// In en, this message translates to:
  /// **'{mode, select, system{System} dark{Dark} light{Light} other{Dark}}'**
  String controlTheme(String mode);

  /// Section label of the theme choice.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get controlThemeLabel;

  /// Section label of the app lock settings.
  ///
  /// In en, this message translates to:
  /// **'App lock'**
  String get controlLockSection;

  /// Switch: ask for the phone lock to open the app.
  ///
  /// In en, this message translates to:
  /// **'Lock the app'**
  String get controlLockTitleSetting;

  /// Under the app lock switch.
  ///
  /// In en, this message translates to:
  /// **'Ask for your fingerprint, face or phone PIN to open the app.'**
  String get controlLockSubtitle;

  /// Label of the choice of how long the app may stay in the background before it locks.
  ///
  /// In en, this message translates to:
  /// **'Lock again after'**
  String get controlLockAfter;

  /// A choice of how long the app may stay in the background before it locks.
  ///
  /// In en, this message translates to:
  /// **'{minutes, plural, =0{Right away} =1{1 min} other{{minutes} min}}'**
  String controlLockAfterMinutes(int minutes);

  /// Snackbar when the phone has no fingerprint, face or PIN to lock the app with.
  ///
  /// In en, this message translates to:
  /// **'Set a screen lock on this phone first.'**
  String get controlLockUnavailable;

  /// Shown in the system fingerprint / face / PIN prompt.
  ///
  /// In en, this message translates to:
  /// **'Unlock botbotbot'**
  String get controlLockReason;

  /// Heading of the lock screen covering the app.
  ///
  /// In en, this message translates to:
  /// **'botbotbot is locked'**
  String get controlLockTitle;

  /// Button on the lock screen: asks for the phone lock.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get controlLockUnlock;

  /// Title of the machines screen.
  ///
  /// In en, this message translates to:
  /// **'Machines'**
  String get controlMachinesTitle;

  /// Badge on the machine the app uses now.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get controlMachineActive;

  /// Status of a machine while the app asks it how it is.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get controlMachineChecking;

  /// Status of a machine that answers but did not say more.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get controlMachineOnline;

  /// Status of a machine that answers, with its number of bots.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Online · 1 bot} other{Online · {count} bots}}'**
  String controlMachineOnlineBots(int count);

  /// Status of a machine that does not answer.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get controlMachineOffline;

  /// Status of the machine when it answered with an error.
  ///
  /// In en, this message translates to:
  /// **'Can\'t reach the machine'**
  String get controlMachineUnreachable;

  /// Status of a machine that refused this phone: it must be paired again.
  ///
  /// In en, this message translates to:
  /// **'Signed out · pair again'**
  String get controlMachineSignedOut;

  /// Status of a machine while the app makes it the active one.
  ///
  /// In en, this message translates to:
  /// **'Switching…'**
  String get controlMachineSwitching;

  /// Snackbar after switching to another machine.
  ///
  /// In en, this message translates to:
  /// **'Now using {name}'**
  String controlMachineSwitched(String name);

  /// Tooltip of the menu button on a machine.
  ///
  /// In en, this message translates to:
  /// **'Machine options'**
  String get controlMachineMenu;

  /// Menu item and button: unpairs this phone from a machine.
  ///
  /// In en, this message translates to:
  /// **'Forget this machine'**
  String get controlMachineForget;

  /// Title of the dialog confirming forgetting a machine.
  ///
  /// In en, this message translates to:
  /// **'Forget {name}?'**
  String controlMachineForgetTitle(String name);

  /// Body of the dialog confirming forgetting a machine.
  ///
  /// In en, this message translates to:
  /// **'This phone is removed from the machine (when it answers) and from this list. Your bots stay on the machine; pair again to use them.'**
  String get controlMachineForgetMessage;

  /// Button: pairs again with a machine that signed this phone out.
  ///
  /// In en, this message translates to:
  /// **'Pair again'**
  String get controlMachinePairAgain;

  /// Button: pairs with another machine (the others stay paired).
  ///
  /// In en, this message translates to:
  /// **'Add a machine'**
  String get controlMachineAdd;

  /// Section heading on the machines screen: the active machine. name is the machine name.
  ///
  /// In en, this message translates to:
  /// **'On {name}'**
  String controlMachineOn(String name);

  /// Row: the Hermes gateway.
  ///
  /// In en, this message translates to:
  /// **'Gateway'**
  String get controlGateway;

  /// The state of the Hermes gateway.
  ///
  /// In en, this message translates to:
  /// **'{state, select, running{Running} stopped{Stopped} starting{Starting} other{{state}}}'**
  String controlGatewayState(String state);

  /// Row and switch: the Hermes scheduler that runs tasks.
  ///
  /// In en, this message translates to:
  /// **'Scheduler'**
  String get controlScheduler;

  /// Under the scheduler when it is on. jobs is e.g. "6 jobs".
  ///
  /// In en, this message translates to:
  /// **'{jobs} · checks every {seconds} s'**
  String controlSchedulerOn(String jobs, int seconds);

  /// Under the scheduler when it is off.
  ///
  /// In en, this message translates to:
  /// **'Off · tasks are paused'**
  String get controlSchedulerOff;

  /// Title of the dialog confirming turning the scheduler off.
  ///
  /// In en, this message translates to:
  /// **'Turn the scheduler off?'**
  String get controlSchedulerOffTitle;

  /// Body of the dialog confirming turning the scheduler off.
  ///
  /// In en, this message translates to:
  /// **'Every running task is paused. Turning it on again resumes only those, not the ones you paused yourself.'**
  String get controlSchedulerOffMessage;

  /// Button: turns the scheduler off.
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get controlSchedulerOffConfirm;

  /// Row: runs hermes doctor on the machine.
  ///
  /// In en, this message translates to:
  /// **'Health check'**
  String get controlHealth;

  /// Button: starts the health check.
  ///
  /// In en, this message translates to:
  /// **'Run'**
  String get controlHealthRun;

  /// Under the health check while it runs.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get controlHealthRunning;

  /// Under the health check when it never ran.
  ///
  /// In en, this message translates to:
  /// **'Not run yet'**
  String get controlHealthNever;

  /// Under the health check when it passed.
  ///
  /// In en, this message translates to:
  /// **'All checks passed at {time}'**
  String controlHealthPassed(String time);

  /// Under the health check when it found problems.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 issue found at {time}} other{{count} issues found at {time}}}'**
  String controlHealthIssues(int count, String time);

  /// Header of the card listing what the health check found.
  ///
  /// In en, this message translates to:
  /// **'Issues'**
  String get controlHealthIssuesHeader;

  /// Row: the Hermes version on the machine.
  ///
  /// In en, this message translates to:
  /// **'Hermes version'**
  String get controlHermesVersion;

  /// Row and screen title: the Hermes logs.
  ///
  /// In en, this message translates to:
  /// **'Logs'**
  String get controlLogs;

  /// Which Hermes log file to show.
  ///
  /// In en, this message translates to:
  /// **'{file, select, agent{Agent} errors{Errors} gateway{Gateway} other{{file}}}'**
  String controlLogsFile(String file);

  /// Hint of the log search field.
  ///
  /// In en, this message translates to:
  /// **'Search the log'**
  String get controlLogsSearch;

  /// How many lines of the log to show.
  ///
  /// In en, this message translates to:
  /// **'{count} lines'**
  String controlLogsLines(int count);

  /// Tooltip of the menu choosing how many lines to show.
  ///
  /// In en, this message translates to:
  /// **'Number of lines'**
  String get controlLogsLinesTooltip;

  /// Tooltip of the button copying the log lines.
  ///
  /// In en, this message translates to:
  /// **'Copy the log'**
  String get controlLogsCopy;

  /// Snackbar after copying the log.
  ///
  /// In en, this message translates to:
  /// **'Log copied'**
  String get controlLogsCopied;

  /// Tooltip of the button loading the log again.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get controlLogsRefresh;

  /// Shown when the log (or the search) has no lines.
  ///
  /// In en, this message translates to:
  /// **'No lines'**
  String get controlLogsEmpty;

  /// Heading of the connect (pairing) screen.
  ///
  /// In en, this message translates to:
  /// **'Connect your Hermes'**
  String get controlConnectTitle;

  /// Under the connect heading.
  ///
  /// In en, this message translates to:
  /// **'Your bots live on a machine you run. This app is the remote control.'**
  String get controlConnectIntro;

  /// Section: machines this phone is paired with.
  ///
  /// In en, this message translates to:
  /// **'Your machines'**
  String get controlConnectKnown;

  /// Section: the address and pairing code fields.
  ///
  /// In en, this message translates to:
  /// **'Connect manually'**
  String get controlConnectManual;

  /// Section above the fields when machines are already paired.
  ///
  /// In en, this message translates to:
  /// **'Add a machine'**
  String get controlConnectAnother;

  /// Button: makes a paired machine the active one.
  ///
  /// In en, this message translates to:
  /// **'Use'**
  String get controlConnectUse;

  /// Label of the field for the companion server address.
  ///
  /// In en, this message translates to:
  /// **'Companion address'**
  String get controlConnectAddress;

  /// Example address in the companion address field. A host name; keep as is.
  ///
  /// In en, this message translates to:
  /// **'hermes.your-tailnet.ts.net'**
  String get controlConnectAddressHint;

  /// Hint of the pairing code field.
  ///
  /// In en, this message translates to:
  /// **'From the pair command on the machine'**
  String get controlConnectCodeHint;

  /// Button: opens the camera to scan the pairing QR code.
  ///
  /// In en, this message translates to:
  /// **'Scan pairing code'**
  String get controlConnectScan;

  /// Main button of the connect screen: pairs with the address and code.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get controlConnect;

  /// Link under the connect button.
  ///
  /// In en, this message translates to:
  /// **'No Hermes yet? Read the setup guide'**
  String get controlConnectGuide;

  /// Title of the setup guide sheet.
  ///
  /// In en, this message translates to:
  /// **'Setting up'**
  String get controlConnectGuideTitle;

  /// First paragraph of the setup guide sheet.
  ///
  /// In en, this message translates to:
  /// **'Run Hermes and the botbotbot companion on a machine you own (see the project README). Then pair this phone with it.'**
  String get controlConnectGuideBody;

  /// Label of the default model card.
  ///
  /// In en, this message translates to:
  /// **'Default model'**
  String get controlModelsDefault;

  /// Under the default model: its provider and how many bots use it.
  ///
  /// In en, this message translates to:
  /// **'{provider} · {count, plural, =0{used by no bot} =1{used by 1 bot} other{used by {count} bots}}'**
  String controlModelsDefaultLine(String provider, int count);

  /// Button: picks another default model.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get controlModelsChange;

  /// Title of the sheet picking the default model.
  ///
  /// In en, this message translates to:
  /// **'Default model'**
  String get controlModelsPickDefault;

  /// Title of the sheet picking the model scheduled tasks use.
  ///
  /// In en, this message translates to:
  /// **'Model for scheduled tasks'**
  String get controlModelsPickScheduled;

  /// In the model picker when no provider can serve a model.
  ///
  /// In en, this message translates to:
  /// **'No provider is set up yet. Add a key or sign in first.'**
  String get controlModelsNoneUsable;

  /// Label of the choice of model for scheduled tasks.
  ///
  /// In en, this message translates to:
  /// **'Scheduled tasks use'**
  String get controlModelsScheduled;

  /// Choice: scheduled tasks use the default model.
  ///
  /// In en, this message translates to:
  /// **'The default'**
  String get controlModelsScheduledDefault;

  /// Choice: scheduled tasks use a model of their own.
  ///
  /// In en, this message translates to:
  /// **'A pinned model'**
  String get controlModelsScheduledPinned;

  /// A model chosen instead of the default.
  ///
  /// In en, this message translates to:
  /// **'Pinned to {model}'**
  String controlModelsPinnedTo(String model);

  /// Section: the model providers.
  ///
  /// In en, this message translates to:
  /// **'Providers'**
  String get controlModelsProviders;

  /// Section: bots that do not use the default model.
  ///
  /// In en, this message translates to:
  /// **'Bots on a different model'**
  String get controlModelsOtherBots;

  /// Note under the providers. .env is a file name.
  ///
  /// In en, this message translates to:
  /// **'Keys stay in .env on the machine. The app only shows whether one is set.'**
  String get controlModelsKeysNote;

  /// State of a local endpoint provider that answers.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Connected} =1{Connected · 1 model} other{Connected · {count} models}}'**
  String controlProviderConnected(int count);

  /// State of a local endpoint provider that does not answer.
  ///
  /// In en, this message translates to:
  /// **'Can\'t reach it'**
  String get controlProviderUnreachable;

  /// State of a provider whose API key is set.
  ///
  /// In en, this message translates to:
  /// **'Key saved'**
  String get controlProviderKeySaved;

  /// State of a provider without a key.
  ///
  /// In en, this message translates to:
  /// **'Not set up'**
  String get controlProviderNotSetUp;

  /// State of a sign-in provider that is signed in.
  ///
  /// In en, this message translates to:
  /// **'Signed in'**
  String get controlProviderSignedIn;

  /// State of a sign-in provider that is not signed in.
  ///
  /// In en, this message translates to:
  /// **'Not signed in'**
  String get controlProviderNotSignedIn;

  /// Button: adds a provider by setting its key.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get controlProviderAdd;

  /// Button: signs the machine in to a provider.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get controlProviderSignIn;

  /// Button: sets an API key that is not set.
  ///
  /// In en, this message translates to:
  /// **'Set'**
  String get controlKeySet;

  /// Button: replaces an API key that is set.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get controlKeyReplace;

  /// Button and tooltip: removes an API key.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get controlKeyClear;

  /// Under a key that is set.
  ///
  /// In en, this message translates to:
  /// **'Set · {description}'**
  String controlKeySetLine(String description);

  /// Under a key that is not set.
  ///
  /// In en, this message translates to:
  /// **'Not set · {description}'**
  String controlKeyNotSetLine(String description);

  /// Title of the dialog asking for a key value. name is the key name.
  ///
  /// In en, this message translates to:
  /// **'Set {name}'**
  String controlKeyDialogTitle(String name);

  /// Label of the (hidden) key value field.
  ///
  /// In en, this message translates to:
  /// **'Value'**
  String get controlKeyValueLabel;

  /// Under the key value field.
  ///
  /// In en, this message translates to:
  /// **'Saved in .env for every bot on the machine. It is never shown again.'**
  String get controlKeyDialogNote;

  /// Snackbar after saving a key.
  ///
  /// In en, this message translates to:
  /// **'{name} saved'**
  String controlKeySaved(String name);

  /// Snackbar after clearing a key.
  ///
  /// In en, this message translates to:
  /// **'{name} cleared'**
  String controlKeyCleared(String name);

  /// Title of the dialog confirming clearing a key.
  ///
  /// In en, this message translates to:
  /// **'Clear {name}?'**
  String controlKeyClearTitle(String name);

  /// Body of the dialog confirming clearing a key.
  ///
  /// In en, this message translates to:
  /// **'It is removed from every bot on the machine. Providers that need it stop working.'**
  String get controlKeyClearMessage;

  /// Button: shows the advanced keys that are not set.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Show 1 more key} other{Show {count} more keys}}'**
  String controlKeysShowAdvanced(int count);

  /// Button: hides the advanced keys again.
  ///
  /// In en, this message translates to:
  /// **'Show fewer keys'**
  String get controlKeysHideAdvanced;

  /// Title of the provider sign-in dialog.
  ///
  /// In en, this message translates to:
  /// **'Sign in to {provider}'**
  String controlSignInTitle(String provider);

  /// Sign-in dialog: before the verification link.
  ///
  /// In en, this message translates to:
  /// **'Open this page (on any device):'**
  String get controlSignInStep1;

  /// Sign-in dialog: before the one-time code.
  ///
  /// In en, this message translates to:
  /// **'And enter this code:'**
  String get controlSignInStep2;

  /// Sign-in dialog while it waits for the user.
  ///
  /// In en, this message translates to:
  /// **'Waiting for you to finish…'**
  String get controlSignInWaiting;

  /// Sign-in dialog when the code ran out.
  ///
  /// In en, this message translates to:
  /// **'The code expired. Try again.'**
  String get controlSignInExpired;

  /// Sign-in dialog when the provider refused.
  ///
  /// In en, this message translates to:
  /// **'The sign-in didn\'t go through. Try again.'**
  String get controlSignInFailed;

  /// Snackbar after a provider sign-in.
  ///
  /// In en, this message translates to:
  /// **'Signed in to {provider}'**
  String controlSignInDone(String provider);

  /// Title of the capabilities screen.
  ///
  /// In en, this message translates to:
  /// **'Skills and tools'**
  String get controlCapTitle;

  /// Tab: skills.
  ///
  /// In en, this message translates to:
  /// **'Skills'**
  String get controlCapSkills;

  /// Tab: plugins.
  ///
  /// In en, this message translates to:
  /// **'Plugins'**
  String get controlCapPlugins;

  /// Tab: MCP servers.
  ///
  /// In en, this message translates to:
  /// **'MCP servers'**
  String get controlCapMcp;

  /// Pill: the switches act on every bot.
  ///
  /// In en, this message translates to:
  /// **'All bots'**
  String get controlCapAllBots;

  /// Accessibility label of a bot face: the switches act on that bot.
  ///
  /// In en, this message translates to:
  /// **'{name} only'**
  String controlCapBotOnly(String name);

  /// Hint of the skills search field.
  ///
  /// In en, this message translates to:
  /// **'Search skills'**
  String get controlCapSearch;

  /// Under a capability on for some bots only. names is a list of bot names.
  ///
  /// In en, this message translates to:
  /// **'Off for some · on for {names}'**
  String controlCapOnFor(String names);

  /// Empty skills list.
  ///
  /// In en, this message translates to:
  /// **'No skills on this machine'**
  String get controlCapNoSkills;

  /// Empty search result.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches'**
  String get controlCapNoMatch;

  /// Empty plugins list.
  ///
  /// In en, this message translates to:
  /// **'No plugins on this machine'**
  String get controlCapNoPlugins;

  /// Empty MCP servers list.
  ///
  /// In en, this message translates to:
  /// **'No MCP servers on this machine'**
  String get controlCapNoMcp;

  /// Under a plugin that needs authentication.
  ///
  /// In en, this message translates to:
  /// **'Needs a sign-in on the machine'**
  String get controlCapNeedsAuth;

  /// How many tools an MCP server offers.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 tool} other{{count} tools}}'**
  String controlCapTools(int count);

  /// Banner after a plugin or MCP server change.
  ///
  /// In en, this message translates to:
  /// **'Restart the gateway to apply the change.'**
  String get controlCapRestartNeeded;

  /// Button: connects to an MCP server and lists its tools.
  ///
  /// In en, this message translates to:
  /// **'Test'**
  String get controlMcpTest;

  /// Title of the MCP test result when it connected.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Connected · 1 tool} other{Connected · {count} tools}}'**
  String controlMcpTestOk(int count);

  /// Title of the MCP test result when it failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t connect'**
  String get controlMcpTestFailed;

  /// MCP test failure without a message.
  ///
  /// In en, this message translates to:
  /// **'The server gave no reason.'**
  String get controlMcpTestNoDetail;

  /// Button: opens the skills hub.
  ///
  /// In en, this message translates to:
  /// **'Browse the skills hub'**
  String get controlHubBrowse;

  /// Title of the skills hub sheet.
  ///
  /// In en, this message translates to:
  /// **'Skills hub'**
  String get controlHubTitle;

  /// Hint of the hub search field.
  ///
  /// In en, this message translates to:
  /// **'Search the hub'**
  String get controlHubSearch;

  /// Button: installs a hub skill.
  ///
  /// In en, this message translates to:
  /// **'Install'**
  String get controlHubInstall;

  /// Snackbar after starting a hub skill install.
  ///
  /// In en, this message translates to:
  /// **'Installing {name}. It shows in the list when done.'**
  String controlHubInstalling(String name);

  /// In the config.yaml app bar: the machine name.
  ///
  /// In en, this message translates to:
  /// **'on {machine}'**
  String controlConfigOn(String machine);

  /// Label of the bot (Hermes profile) selector on config.yaml.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get controlConfigProfile;

  /// Status bar when Hermes has no warnings about config.yaml.
  ///
  /// In en, this message translates to:
  /// **'No problems found'**
  String get controlConfigNoIssues;

  /// Header of the config.yaml warnings card.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 problem} other{{count} problems}}'**
  String controlConfigIssues(int count);

  /// One warning Hermes has about config.yaml.
  ///
  /// In en, this message translates to:
  /// **'{severity}: {message}'**
  String controlConfigIssueLine(String severity, String message);

  /// Shown when config.yaml was edited and not saved.
  ///
  /// In en, this message translates to:
  /// **'Unsaved changes'**
  String get controlConfigUnsaved;

  /// Button and sheet title: earlier versions of config.yaml.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get controlConfigHistory;

  /// Empty history of config.yaml.
  ///
  /// In en, this message translates to:
  /// **'No earlier versions'**
  String get controlConfigHistoryEmpty;

  /// Under the empty history.
  ///
  /// In en, this message translates to:
  /// **'A version is kept each time you save from the app.'**
  String get controlConfigHistoryEmptyMessage;

  /// Size of an earlier version of config.yaml.
  ///
  /// In en, this message translates to:
  /// **'{bytes} bytes'**
  String controlConfigRevisionSize(int bytes);

  /// Button: puts an earlier version in the editor (not saved yet).
  ///
  /// In en, this message translates to:
  /// **'Restore into the editor'**
  String get controlConfigRestore;

  /// Note under the config.yaml editor. <kept on the machine> is literal text in the file.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Secrets are kept out of this file. Change them under API keys.} =1{1 secret shows as <kept on the machine>: leave it where it is to keep it. Change keys under API keys.} other{{count} secrets show as <kept on the machine>: leave them where they are to keep them. Change keys under API keys.}}'**
  String controlConfigSecretsNote(int count);

  /// Note under the config.yaml editor.
  ///
  /// In en, this message translates to:
  /// **'Hermes rewrites the file when it saves: comments and formatting are not kept.'**
  String get controlConfigCommentsNote;

  /// Switch: restart the gateway when config.yaml is saved.
  ///
  /// In en, this message translates to:
  /// **'Restart the gateway after saving'**
  String get controlConfigRestartAfter;

  /// Button: drops the unsaved changes.
  ///
  /// In en, this message translates to:
  /// **'Revert'**
  String get controlConfigRevert;

  /// Button: saves config.yaml and restarts the gateway.
  ///
  /// In en, this message translates to:
  /// **'Save and restart gateway'**
  String get controlConfigSaveRestart;

  /// Snackbar after saving config.yaml.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get controlConfigSaved;

  /// Snackbar after saving config.yaml with a restart.
  ///
  /// In en, this message translates to:
  /// **'Saved · gateway restarting'**
  String get controlConfigSavedRestart;

  /// Header of the card explaining why config.yaml was not saved.
  ///
  /// In en, this message translates to:
  /// **'Not saved'**
  String get controlConfigNotSaved;

  /// Why config.yaml was not saved. detail is the parser message.
  ///
  /// In en, this message translates to:
  /// **'The text is not valid YAML. {detail}'**
  String controlConfigInvalidYaml(String detail);

  /// Why config.yaml was not saved: a masked secret moved.
  ///
  /// In en, this message translates to:
  /// **'A <kept on the machine> value was moved or changed. Put it back where it was, or set the key under API keys.'**
  String get controlConfigSecretMoved;

  /// Title of the dialog when leaving config.yaml with unsaved changes.
  ///
  /// In en, this message translates to:
  /// **'Discard your changes?'**
  String get controlConfigDiscardTitle;

  /// Body of the dialog when leaving config.yaml with unsaved changes.
  ///
  /// In en, this message translates to:
  /// **'The edits to config.yaml are not saved.'**
  String get controlConfigDiscardMessage;

  /// Button: drops the unsaved changes and leaves.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get controlConfigDiscard;

  /// Title of the Chats tab.
  ///
  /// In en, this message translates to:
  /// **'Chats'**
  String get chatsTitle;

  /// Machine pill on Chats before the machine's name is known.
  ///
  /// In en, this message translates to:
  /// **'Machine'**
  String get chatsMachine;

  /// Machine pill on Chats: the machine answers.
  ///
  /// In en, this message translates to:
  /// **'online'**
  String get chatsMachineOnline;

  /// Machine pill on Chats: the machine does not answer.
  ///
  /// In en, this message translates to:
  /// **'offline'**
  String get chatsMachineOffline;

  /// Hint of the search field on Chats.
  ///
  /// In en, this message translates to:
  /// **'Search bots and rooms'**
  String get chatsSearchHint;

  /// Tooltip of the button that clears the Chats search.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get chatsSearchClear;

  /// Chats filter: every bot and room.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get chatsFilterAll;

  /// Chats filter: bots running a task now, with how many.
  ///
  /// In en, this message translates to:
  /// **'Running {count}'**
  String chatsFilterRunning(int count);

  /// Chats filter: bots waiting on an approval or answer, with how many.
  ///
  /// In en, this message translates to:
  /// **'Needs you {count}'**
  String chatsFilterNeedsYou(int count);

  /// Chats filter: rooms only.
  ///
  /// In en, this message translates to:
  /// **'Rooms'**
  String get chatsFilterRooms;

  /// Loading state of Chats.
  ///
  /// In en, this message translates to:
  /// **'Loading your bots…'**
  String get chatsLoading;

  /// Generic loading state of a Chats-group screen.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get chatsLoadingShort;

  /// Row preview on Chats: the bot runs a task.
  ///
  /// In en, this message translates to:
  /// **'Running: {task}'**
  String chatsRunning(String task);

  /// Row preview on Chats: the bot runs a task, with its progress.
  ///
  /// In en, this message translates to:
  /// **'Running: {task}, step {step} of {steps}'**
  String chatsRunningStep(String task, int step, int steps);

  /// Tag on a Chats row: the bot waits on an approval or answer.
  ///
  /// In en, this message translates to:
  /// **'Needs you'**
  String get chatsNeedsYou;

  /// Preview of the user's own last message.
  ///
  /// In en, this message translates to:
  /// **'You: {text}'**
  String chatsYouSaid(String text);

  /// Preview of a room's last message, by a bot.
  ///
  /// In en, this message translates to:
  /// **'{author}: {text}'**
  String chatsAuthorSaid(String author, String text);

  /// Row preview on Chats for a bot with no messages and no role.
  ///
  /// In en, this message translates to:
  /// **'Say hi'**
  String get chatsSayHi;

  /// Preview of a room with no messages; title of an empty room.
  ///
  /// In en, this message translates to:
  /// **'No messages yet'**
  String get chatsRoomEmpty;

  /// Button on Chats that makes a bot.
  ///
  /// In en, this message translates to:
  /// **'New bot'**
  String get chatsNewBot;

  /// Button that makes a room (a group chat of bots); title of that screen.
  ///
  /// In en, this message translates to:
  /// **'New room'**
  String get chatsNewRoom;

  /// Empty state of the Rooms filter.
  ///
  /// In en, this message translates to:
  /// **'No rooms yet'**
  String get chatsNoRoomsTitle;

  /// Under chatsNoRoomsTitle.
  ///
  /// In en, this message translates to:
  /// **'A room is a group chat of two to six bots and you.'**
  String get chatsNoRoomsMessage;

  /// Chats search found nothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches “{query}”'**
  String chatsNoMatch(String query);

  /// Empty state of the Running filter.
  ///
  /// In en, this message translates to:
  /// **'Nothing is running right now'**
  String get chatsNoneRunning;

  /// Empty state of the Needs you filter.
  ///
  /// In en, this message translates to:
  /// **'Nothing needs you right now'**
  String get chatsNoneWaiting;

  /// Empty state of Chats with no bots.
  ///
  /// In en, this message translates to:
  /// **'No bots on this machine'**
  String get chatsNoBotsTitle;

  /// Under chatsNoBotsTitle.
  ///
  /// In en, this message translates to:
  /// **'Make one to get started.'**
  String get chatsNoBotsMessage;

  /// Time of a row on a chat list: within the last minute.
  ///
  /// In en, this message translates to:
  /// **'now'**
  String get chatsTimeNow;

  /// Time of a row on a chat list: yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get chatsTimeYesterday;

  /// Tooltip of a close button.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get chatsClose;

  /// Button that creates a bot or room.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get chatsCreate;

  /// Title of the New bot screen.
  ///
  /// In en, this message translates to:
  /// **'New bot'**
  String get chatsNewBotTitle;

  /// Shown while a bot is created.
  ///
  /// In en, this message translates to:
  /// **'Setting up {name}. This takes a few seconds.'**
  String chatsNewBotCreating(String name);

  /// A bot could not be created (no detail from the server).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t make the bot. Try again.'**
  String get chatsNewBotFailed;

  /// Footnote of New bot. Hermes is a product name.
  ///
  /// In en, this message translates to:
  /// **'Each bot is its own Hermes profile, with separate memory, skills and keys. Persona and machine are under Advanced.'**
  String get chatsNewBotFootnote;

  /// Label of a bot's name field.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get chatsBotName;

  /// Error under an empty bot name.
  ///
  /// In en, this message translates to:
  /// **'Give it a name.'**
  String get chatsBotNameMissing;

  /// Label of a bot's role field.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get chatsBotRole;

  /// Example role in the role field.
  ///
  /// In en, this message translates to:
  /// **'Research analyst'**
  String get chatsBotRoleHint;

  /// Label of a bot's ID (its Hermes profile name).
  ///
  /// In en, this message translates to:
  /// **'ID'**
  String get chatsBotId;

  /// Help under the bot ID field.
  ///
  /// In en, this message translates to:
  /// **'Letters, digits, - and _. It can\'t be changed later.'**
  String get chatsBotIdHelp;

  /// Error under an empty bot ID.
  ///
  /// In en, this message translates to:
  /// **'Give it an ID.'**
  String get chatsBotIdMissing;

  /// Error under an invalid bot ID.
  ///
  /// In en, this message translates to:
  /// **'Start with a letter or digit; then letters, digits, - and _ (up to 64).'**
  String get chatsBotIdInvalid;

  /// Error: the ID 'default' is reserved.
  ///
  /// In en, this message translates to:
  /// **'That ID belongs to the main bot.'**
  String get chatsBotIdTaken;

  /// Label of a bot's description field.
  ///
  /// In en, this message translates to:
  /// **'What it does'**
  String get chatsBotWhat;

  /// Example description of a bot.
  ///
  /// In en, this message translates to:
  /// **'Tracks competitors and reports back with sources.'**
  String get chatsBotWhatHint;

  /// Label of the fresh / copy choice on New bot.
  ///
  /// In en, this message translates to:
  /// **'Start from'**
  String get chatsStartFrom;

  /// New bot starts empty.
  ///
  /// In en, this message translates to:
  /// **'Fresh'**
  String get chatsStartFresh;

  /// New bot starts as a copy of another bot.
  ///
  /// In en, this message translates to:
  /// **'Copy a bot'**
  String get chatsStartClone;

  /// Under the bot picker when copying a bot.
  ///
  /// In en, this message translates to:
  /// **'The copy gets that bot\'s persona, skills, memory, keys and tools.'**
  String get chatsStartCloneNote;

  /// Label of the tool chips on New bot.
  ///
  /// In en, this message translates to:
  /// **'Tools it can use'**
  String get chatsBotTools;

  /// Tool: web search.
  ///
  /// In en, this message translates to:
  /// **'Web search'**
  String get chatsToolWeb;

  /// Tool: a web browser.
  ///
  /// In en, this message translates to:
  /// **'Browser'**
  String get chatsToolBrowser;

  /// Tool: memory.
  ///
  /// In en, this message translates to:
  /// **'Memory'**
  String get chatsToolMemory;

  /// Tool: reading and writing files.
  ///
  /// In en, this message translates to:
  /// **'Files'**
  String get chatsToolFiles;

  /// Tool: running commands.
  ///
  /// In en, this message translates to:
  /// **'Terminal'**
  String get chatsToolTerminal;

  /// Tool: messaging other bots.
  ///
  /// In en, this message translates to:
  /// **'Message other bots'**
  String get chatsToolOtherBots;

  /// Button that picks another face for a bot.
  ///
  /// In en, this message translates to:
  /// **'Shuffle face'**
  String get chatsShuffleFace;

  /// Colour swatch name, for screen readers.
  ///
  /// In en, this message translates to:
  /// **'Yellow'**
  String get chatsColorYellow;

  /// Colour swatch name, for screen readers.
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get chatsColorBlue;

  /// Colour swatch name, for screen readers.
  ///
  /// In en, this message translates to:
  /// **'Orange'**
  String get chatsColorOrange;

  /// Colour swatch name, for screen readers.
  ///
  /// In en, this message translates to:
  /// **'Purple'**
  String get chatsColorPurple;

  /// Colour swatch name, for screen readers.
  ///
  /// In en, this message translates to:
  /// **'Green'**
  String get chatsColorGreen;

  /// Tooltip of the back button of a bot's chat.
  ///
  /// In en, this message translates to:
  /// **'Back to chats'**
  String get chatsBackToChats;

  /// Tooltip of the threads button of a bot's chat.
  ///
  /// In en, this message translates to:
  /// **'All threads'**
  String get chatsAllThreads;

  /// Under a bot's name in its chat.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 task running} other{{count} tasks running}}'**
  String chatsTasksRunning(int count);

  /// A bot's always-on conversation.
  ///
  /// In en, this message translates to:
  /// **'Bot Chat'**
  String get chatsBotChat;

  /// Under Bot Chat on the threads screen.
  ///
  /// In en, this message translates to:
  /// **'The always-on conversation. Pinned, never forks.'**
  String get chatsBotChatAbout;

  /// Chip of an open side chat (a separate conversation with the bot).
  ///
  /// In en, this message translates to:
  /// **'Side chat'**
  String get chatsSideChat;

  /// Composer mode: send as a chat message.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get chatsComposerChat;

  /// Composer mode: make a task from the text.
  ///
  /// In en, this message translates to:
  /// **'Task'**
  String get chatsComposerTask;

  /// Composer hint in Task mode.
  ///
  /// In en, this message translates to:
  /// **'Describe the task'**
  String get chatsComposerTaskHint;

  /// Tooltip of the send button in Task mode.
  ///
  /// In en, this message translates to:
  /// **'Make a task'**
  String get chatsComposerMakeTask;

  /// Title of a bot's threads screen.
  ///
  /// In en, this message translates to:
  /// **'{bot}\'s threads'**
  String chatsThreadsTitle(String bot);

  /// Section of the threads screen.
  ///
  /// In en, this message translates to:
  /// **'Task threads · {count}'**
  String chatsTaskThreads(int count);

  /// Section of the threads screen.
  ///
  /// In en, this message translates to:
  /// **'Side chats · {count}'**
  String chatsSideChats(int count);

  /// Empty task threads section.
  ///
  /// In en, this message translates to:
  /// **'No tasks yet. Switch the composer to Task to make one.'**
  String get chatsNoTaskThreads;

  /// Empty side chats section.
  ///
  /// In en, this message translates to:
  /// **'No side chats.'**
  String get chatsNoSideChats;

  /// A side chat without a title.
  ///
  /// In en, this message translates to:
  /// **'Untitled chat'**
  String get chatsUntitledChat;

  /// A section failed to load.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load this.'**
  String get chatsLoadFailed;

  /// Button that opens a new side chat.
  ///
  /// In en, this message translates to:
  /// **'New chat'**
  String get chatsNewChat;

  /// A side chat could not be made.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open a new chat.'**
  String get chatsNewChatFailed;

  /// Button that makes a task.
  ///
  /// In en, this message translates to:
  /// **'New task'**
  String get chatsNewTask;

  /// State of a task thread.
  ///
  /// In en, this message translates to:
  /// **'Running now'**
  String get chatsTaskRunning;

  /// State of a task thread with progress.
  ///
  /// In en, this message translates to:
  /// **'Running now · step {step} of {steps}'**
  String chatsTaskRunningStep(int step, int steps);

  /// State of a paused task.
  ///
  /// In en, this message translates to:
  /// **'paused'**
  String get chatsTaskPaused;

  /// State of a task whose last run worked.
  ///
  /// In en, this message translates to:
  /// **'last run OK'**
  String get chatsTaskLastOk;

  /// State of a task whose last run failed.
  ///
  /// In en, this message translates to:
  /// **'last run failed'**
  String get chatsTaskLastFailed;

  /// State of a task that never ran.
  ///
  /// In en, this message translates to:
  /// **'not run yet'**
  String get chatsTaskNotRun;

  /// Loading state of a bot's profile.
  ///
  /// In en, this message translates to:
  /// **'Loading the bot…'**
  String get chatsProfileLoading;

  /// Button that edits something.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get chatsEdit;

  /// Title of the sheet that edits a bot's look, name and role.
  ///
  /// In en, this message translates to:
  /// **'Edit bot'**
  String get chatsEditBotTitle;

  /// Button that saves a change.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get chatsSave;

  /// Button that cancels.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get chatsCancel;

  /// A change was refused (no detail from the server).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save that. Try again.'**
  String get chatsChangeFailed;

  /// Tag on a bot's profile.
  ///
  /// In en, this message translates to:
  /// **'Running a task'**
  String get chatsRunningTask;

  /// Tag on a bot's profile, followed by the machine name.
  ///
  /// In en, this message translates to:
  /// **'Running a task on'**
  String get chatsRunningOn;

  /// Count tile on a bot's profile.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get chatsStatTasks;

  /// Count tile on a bot's profile.
  ///
  /// In en, this message translates to:
  /// **'Threads'**
  String get chatsStatThreads;

  /// Count tile on a bot's profile.
  ///
  /// In en, this message translates to:
  /// **'Memories'**
  String get chatsStatMemories;

  /// Section of a bot's profile.
  ///
  /// In en, this message translates to:
  /// **'Tasks'**
  String get chatsSectionTasks;

  /// Section of a bot's profile.
  ///
  /// In en, this message translates to:
  /// **'Setup'**
  String get chatsSectionSetup;

  /// Section of a bot's profile: the tools it may use.
  ///
  /// In en, this message translates to:
  /// **'Tools'**
  String get chatsSectionTools;

  /// A paused task's schedule.
  ///
  /// In en, this message translates to:
  /// **'{schedule} · paused'**
  String chatsTaskPausedSchedule(String schedule);

  /// Screen-reader label of a task's on/off switch.
  ///
  /// In en, this message translates to:
  /// **'{task} enabled'**
  String chatsTaskEnabled(String task);

  /// Row of a bot's setup.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get chatsSetupModel;

  /// The bot uses the main bot's model. Hermes is a product name.
  ///
  /// In en, this message translates to:
  /// **'Same as Hermes ({model})'**
  String chatsModelSameAsHermes(String model);

  /// Row of a bot's setup; title of the persona editor.
  ///
  /// In en, this message translates to:
  /// **'Persona'**
  String get chatsSetupPersona;

  /// Row of a bot's setup.
  ///
  /// In en, this message translates to:
  /// **'Skills and tools'**
  String get chatsSetupSkills;

  /// How many skills are on and MCP servers set up.
  ///
  /// In en, this message translates to:
  /// **'{skills} on · {mcp} MCP'**
  String chatsSkillsSummary(int skills, int mcp);

  /// Row of a bot's setup.
  ///
  /// In en, this message translates to:
  /// **'Memory'**
  String get chatsSetupMemory;

  /// Value of the Memory row.
  ///
  /// In en, this message translates to:
  /// **'View and edit'**
  String get chatsMemoryViewEdit;

  /// Button that copies a bot.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get chatsDuplicate;

  /// Title of the duplicate dialog.
  ///
  /// In en, this message translates to:
  /// **'Duplicate {bot}'**
  String chatsDuplicateTitle(String bot);

  /// Default name of a copied bot.
  ///
  /// In en, this message translates to:
  /// **'{bot} copy'**
  String chatsCopyName(String bot);

  /// A bot was copied.
  ///
  /// In en, this message translates to:
  /// **'Made {bot}'**
  String chatsDuplicated(String bot);

  /// Button that hides a bot from Chats.
  ///
  /// In en, this message translates to:
  /// **'Hide from chats'**
  String get chatsHide;

  /// A bot was hidden.
  ///
  /// In en, this message translates to:
  /// **'Hidden from Chats'**
  String get chatsHidden;

  /// Button that deletes a bot.
  ///
  /// In en, this message translates to:
  /// **'Delete bot'**
  String get chatsDeleteBot;

  /// Title of the delete-bot confirmation.
  ///
  /// In en, this message translates to:
  /// **'Delete {bot}?'**
  String chatsDeleteBotTitle(String bot);

  /// Body of the delete-bot confirmation.
  ///
  /// In en, this message translates to:
  /// **'Its memory, skills, keys and tasks are deleted too. This can\'t be undone.'**
  String get chatsDeleteBotMessage;

  /// A bot was deleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted {bot}'**
  String chatsDeleted(String bot);

  /// Note on the main bot's profile.
  ///
  /// In en, this message translates to:
  /// **'The main bot can\'t be hidden or deleted.'**
  String get chatsMainBotNote;

  /// Help on the persona editor. SOUL.md is a file name.
  ///
  /// In en, this message translates to:
  /// **'Who the bot is and how it talks (its SOUL.md).'**
  String get chatsPersonaHelp;

  /// The persona was saved.
  ///
  /// In en, this message translates to:
  /// **'Persona saved'**
  String get chatsPersonaSaved;

  /// Title of a bot's memories.
  ///
  /// In en, this message translates to:
  /// **'What {bot} remembers'**
  String chatsMemoriesTitle(String bot);

  /// Memories the bot keeps for itself.
  ///
  /// In en, this message translates to:
  /// **'Its notes'**
  String get chatsMemoriesAboutBot;

  /// Memories the bot keeps about the user.
  ///
  /// In en, this message translates to:
  /// **'About you'**
  String get chatsMemoriesAboutYou;

  /// Empty memories.
  ///
  /// In en, this message translates to:
  /// **'Nothing remembered yet'**
  String get chatsNoMemoriesTitle;

  /// Under chatsNoMemoriesTitle.
  ///
  /// In en, this message translates to:
  /// **'{bot} saves what it learns here as you talk.'**
  String chatsNoMemoriesMessage(String bot);

  /// Title of the edit-memory dialog.
  ///
  /// In en, this message translates to:
  /// **'Edit memory'**
  String get chatsEditMemoryTitle;

  /// Button that deletes a memory.
  ///
  /// In en, this message translates to:
  /// **'Forget'**
  String get chatsForget;

  /// Title of the forget-memory confirmation.
  ///
  /// In en, this message translates to:
  /// **'Forget this?'**
  String get chatsForgetTitle;

  /// Tooltip of a more-actions menu.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get chatsMore;

  /// Label of a room's name field.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get chatsRoomName;

  /// Example room name.
  ///
  /// In en, this message translates to:
  /// **'Launch room'**
  String get chatsRoomNameHint;

  /// Section of New room: how many bots are picked, and the allowed range.
  ///
  /// In en, this message translates to:
  /// **'Bots · {count} picked ({min} to {max})'**
  String chatsRoomPick(int count, int min, int max);

  /// A room could not be made.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t make the room. Try again.'**
  String get chatsNewRoomFailed;

  /// Under an empty room's title.
  ///
  /// In en, this message translates to:
  /// **'Say something to start. @name talks to one bot.'**
  String get chatsRoomStart;

  /// A bot is answering in a room.
  ///
  /// In en, this message translates to:
  /// **'{bot} is thinking…'**
  String chatsRoomThinking(String bot);

  /// Composer hint in a room.
  ///
  /// In en, this message translates to:
  /// **'Message the room'**
  String get chatsRoomComposerHint;

  /// A room message was refused.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t send that. Try again.'**
  String get chatsRoomSendFailed;

  /// Banner in a room while reads fail.
  ///
  /// In en, this message translates to:
  /// **'Can\'t reach the room. Trying again…'**
  String get chatsRoomReconnecting;

  /// Menu item that deletes a room.
  ///
  /// In en, this message translates to:
  /// **'Delete room'**
  String get chatsDeleteRoom;

  /// Title of the delete-room confirmation.
  ///
  /// In en, this message translates to:
  /// **'Delete {room}?'**
  String chatsDeleteRoomTitle(String room);

  /// Body of the delete-room confirmation.
  ///
  /// In en, this message translates to:
  /// **'Its messages are deleted and its bots stop.'**
  String get chatsDeleteRoomMessage;

  /// An image in a message could not be shown.
  ///
  /// In en, this message translates to:
  /// **'Image unavailable'**
  String get chatsImageUnavailable;

  /// Screen-reader label of an image in a message.
  ///
  /// In en, this message translates to:
  /// **'Open image'**
  String get chatsOpenImage;

  /// Tooltip of the button that copies a file's path.
  ///
  /// In en, this message translates to:
  /// **'Copy path'**
  String get chatsCopyPath;

  /// A file's path was copied.
  ///
  /// In en, this message translates to:
  /// **'Path copied'**
  String get chatsPathCopied;

  /// Tooltip of the copy button of a code block.
  ///
  /// In en, this message translates to:
  /// **'Copy code'**
  String get chatsCopyCode;

  /// Message menu: copy without markdown.
  ///
  /// In en, this message translates to:
  /// **'Copy as text'**
  String get chatsCopyAsText;

  /// Message menu: show the text to select part of it.
  ///
  /// In en, this message translates to:
  /// **'Select text'**
  String get chatsSelectText;

  /// Button that closes a dialog.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get chatsDone;

  /// A file could not be fetched.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open the file.'**
  String get chatsFileFailed;

  /// A file the app can't fetch; only its path can be copied.
  ///
  /// In en, this message translates to:
  /// **'On the machine'**
  String get chatsFileOnMachine;

  /// Kind of an attached file.
  ///
  /// In en, this message translates to:
  /// **'Image'**
  String get chatsFileImage;

  /// Kind of an attached file.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get chatsFileAudio;

  /// Kind of an attached file.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get chatsFileVideo;

  /// Kind of an attached file.
  ///
  /// In en, this message translates to:
  /// **'PDF'**
  String get chatsFilePdf;

  /// Kind of an attached file.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get chatsFileText;

  /// Kind of an attached file.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get chatsFileArchive;

  /// Kind of an attached file.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get chatsFileOther;

  /// A bot's model when it has none of its own and Hermes's model isn't known yet
  ///
  /// In en, this message translates to:
  /// **'Same as Hermes'**
  String get chatsModelSameAsHermesShort;

  /// New bot copied from another: keep the copied bot's model
  ///
  /// In en, this message translates to:
  /// **'Same as {bot}'**
  String chatsModelSameAsBot(String bot);

  /// Title of the sheet that picks one bot's model
  ///
  /// In en, this message translates to:
  /// **'Model for {bot}'**
  String chatsPickBotModel(String bot);

  /// Title of the sheet that picks a new bot's model
  ///
  /// In en, this message translates to:
  /// **'Model for the new bot'**
  String get chatsPickNewBotModel;

  /// Profile button of a hidden bot: show it in Chats again
  ///
  /// In en, this message translates to:
  /// **'Show in Chats'**
  String get chatsUnhide;

  /// Snackbar after a hidden bot is shown in Chats again
  ///
  /// In en, this message translates to:
  /// **'Back in Chats'**
  String get chatsUnhidden;

  /// Button under the Chats list that lists the bots hidden from it
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 hidden bot} other{{count} hidden bots}}'**
  String chatsHiddenCount(int count);

  /// Title of the sheet listing hidden bots
  ///
  /// In en, this message translates to:
  /// **'Hidden from Chats'**
  String get chatsHiddenTitle;

  /// Where a Needs you request came from: a scheduled task's run
  ///
  /// In en, this message translates to:
  /// **'From {task}'**
  String activityFromTask(String task);

  /// Where a Needs you request came from: the bot's Bot Chat
  ///
  /// In en, this message translates to:
  /// **'In Bot Chat'**
  String get activityInBotChat;

  /// Where a Needs you request came from: another conversation with the bot
  ///
  /// In en, this message translates to:
  /// **'In a side chat'**
  String get activityInSideChat;

  /// Link from a Needs you card to the task that raised it
  ///
  /// In en, this message translates to:
  /// **'Open task'**
  String get activityOpenTask;

  /// Link from a Needs you card to the chat it was raised in
  ///
  /// In en, this message translates to:
  /// **'Open chat'**
  String get activityOpenChat;

  /// New Bot: shows or hides the persona and machine
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get chatsAdvanced;

  /// Hint of the Persona field on New Bot
  ///
  /// In en, this message translates to:
  /// **'Who the bot is and how it talks (SOUL.md). Leave empty for Hermes\'s default.'**
  String get chatsPersonaHint;

  /// Tooltip of the button that stops the bot's reply in progress.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get chatStop;

  /// The stop request failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t stop the reply. Try again.'**
  String get chatStopFailed;

  /// Stop was pressed before the bot's turn had started on the server.
  ///
  /// In en, this message translates to:
  /// **'The reply is still starting. Try again in a moment.'**
  String get chatStopNotStarted;

  /// Under a bot reply the user stopped; the text so far stays.
  ///
  /// In en, this message translates to:
  /// **'You stopped this reply.'**
  String get chatReplyStopped;

  /// Title of the sheet that asks what to do with a message sent while the bot replies.
  ///
  /// In en, this message translates to:
  /// **'{botName} is still replying'**
  String chatBusyTitle(String botName);

  /// Sheet option: send the message when the reply ends (the default).
  ///
  /// In en, this message translates to:
  /// **'Queue'**
  String get chatBusyQueue;

  /// Explains the Queue option.
  ///
  /// In en, this message translates to:
  /// **'Sends it when this reply ends'**
  String get chatBusyQueueAbout;

  /// Sheet option: add the message to the reply in progress, steering it.
  ///
  /// In en, this message translates to:
  /// **'Redirect now'**
  String get chatBusyRedirect;

  /// Explains the Redirect now option.
  ///
  /// In en, this message translates to:
  /// **'Adds it to the reply in progress, so the bot changes course'**
  String get chatBusyRedirectAbout;

  /// Shown instead of the Redirect explanation while the turn has no run yet.
  ///
  /// In en, this message translates to:
  /// **'The reply has not started yet, so it can only be queued'**
  String get chatBusyRedirectUnavailable;

  /// Snackbar: steering failed and the message went into the queue instead.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t redirect the reply now, so your message was queued.'**
  String get chatRedirectQueued;

  /// Snackbar: steering a queued message failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t redirect the reply. It stays queued.'**
  String get chatRedirectFailed;

  /// Heading of the queued messages above the composer.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 queued message} other{{count} queued messages}}'**
  String chatQueueTitle(int count);

  /// Shown on the queue after the user pressed Stop.
  ///
  /// In en, this message translates to:
  /// **'Paused because you stopped the reply'**
  String get chatQueuePaused;

  /// Button that lets a paused queue send its messages.
  ///
  /// In en, this message translates to:
  /// **'Send now'**
  String get chatQueueResume;

  /// Menu item: edit a queued message.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get chatQueueEdit;

  /// Menu item: remove a queued message.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get chatQueueRemove;

  /// Menu item: send a queued message as a redirect of the reply in progress.
  ///
  /// In en, this message translates to:
  /// **'Redirect now'**
  String get chatQueueRedirect;

  /// Title of the dialog that edits a queued message.
  ///
  /// In en, this message translates to:
  /// **'Edit queued message'**
  String get chatQueueEditTitle;

  /// Tooltip of a queued message's menu.
  ///
  /// In en, this message translates to:
  /// **'Queued message actions'**
  String get chatQueueActions;

  /// Tooltip of a side chat's menu.
  ///
  /// In en, this message translates to:
  /// **'Chat actions'**
  String get chatsChatActions;

  /// Menu item: rename a side chat.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get chatsRename;

  /// Title of the rename dialog.
  ///
  /// In en, this message translates to:
  /// **'Rename chat'**
  String get chatsRenameTitle;

  /// Hint of the rename field.
  ///
  /// In en, this message translates to:
  /// **'Chat name'**
  String get chatsRenameHint;

  /// Menu item: pin a side chat to the top of the list.
  ///
  /// In en, this message translates to:
  /// **'Pin'**
  String get chatsPin;

  /// Menu item: unpin a side chat.
  ///
  /// In en, this message translates to:
  /// **'Unpin'**
  String get chatsUnpin;

  /// Accessibility label of the pin mark on a side chat.
  ///
  /// In en, this message translates to:
  /// **'Pinned'**
  String get chatsPinned;

  /// Menu item: archive a side chat.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get chatsArchive;

  /// Snackbar after archiving a side chat.
  ///
  /// In en, this message translates to:
  /// **'Chat archived'**
  String get chatsArchivedNote;

  /// Snackbar action that undoes the last change.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get chatsUndo;

  /// Button/menu item: bring an archived chat back.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get chatsRestore;

  /// Snackbar after restoring an archived chat.
  ///
  /// In en, this message translates to:
  /// **'Chat restored'**
  String get chatsRestoredNote;

  /// Menu item: delete a side chat.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get chatsDelete;

  /// Title of the delete confirmation.
  ///
  /// In en, this message translates to:
  /// **'Delete this chat?'**
  String get chatsDeleteTitle;

  /// Body of the delete confirmation.
  ///
  /// In en, this message translates to:
  /// **'“{title}” and its messages are deleted for good, on {botName} too.'**
  String chatsDeleteMessage(String title, String botName);

  /// Delete refused because a turn is running in the chat.
  ///
  /// In en, this message translates to:
  /// **'{botName} is replying in this chat. Stop the reply or let it finish, then delete it.'**
  String chatsDeleteBusy(String botName);

  /// Tooltip/menu item that opens the archived chats.
  ///
  /// In en, this message translates to:
  /// **'Archived chats'**
  String get chatsArchivedAction;

  /// Title of the archived chats screen.
  ///
  /// In en, this message translates to:
  /// **'Archived chats'**
  String get chatsArchivedTitle;

  /// Empty state of the archived chats screen.
  ///
  /// In en, this message translates to:
  /// **'No archived chats'**
  String get chatsNoArchivedTitle;

  /// Empty state message of the archived chats screen.
  ///
  /// In en, this message translates to:
  /// **'Chats you archive wait here, ready to restore.'**
  String get chatsNoArchivedMessage;

  /// Note on the archived chats screen when the server cannot list them.
  ///
  /// In en, this message translates to:
  /// **'Showing chats archived on this phone. Chats archived elsewhere show up once Hermes management is set up.'**
  String get chatsArchivedLocalOnly;

  /// Tooltip of the button that opens side chat search.
  ///
  /// In en, this message translates to:
  /// **'Search chats'**
  String get chatsSideChatSearch;

  /// Hint of the side chat search field.
  ///
  /// In en, this message translates to:
  /// **'Search side chats'**
  String get chatsSideChatSearchHint;

  /// Explains what side chat search covers.
  ///
  /// In en, this message translates to:
  /// **'Searches chat names and the messages synced on this phone.'**
  String get chatsSideChatSearchNote;

  /// No search results.
  ///
  /// In en, this message translates to:
  /// **'No chats match “{query}”'**
  String chatsSideChatSearchEmpty(String query);

  /// Subtitle of a search result whose chat name matched.
  ///
  /// In en, this message translates to:
  /// **'Name matches'**
  String get chatsSideChatSearchNameMatch;

  /// Tag on a search result from an archived chat.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get chatsSideChatSearchArchived;

  /// Button that stops the task's run in progress.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get tasksStop;

  /// Snackbar after stopping a task run.
  ///
  /// In en, this message translates to:
  /// **'Run stopped'**
  String get tasksStopped;

  /// Snackbar when Stop found no run in progress.
  ///
  /// In en, this message translates to:
  /// **'Nothing was running'**
  String get tasksNothingToStop;

  /// Tooltip of the composer button that adds photos or files to a message.
  ///
  /// In en, this message translates to:
  /// **'Attach'**
  String get chatAttach;

  /// Attach sheet: pick photos from the phone library.
  ///
  /// In en, this message translates to:
  /// **'Photo library'**
  String get chatAttachPhotos;

  /// Attach sheet: take a photo with the camera.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get chatAttachCamera;

  /// Attach sheet: pick any file.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get chatAttachFile;

  /// Attach sheet: what happens to a file that is attached.
  ///
  /// In en, this message translates to:
  /// **'Goes to the bot\'s machine, where the bot can open it'**
  String get chatAttachFileAbout;

  /// Tooltip of the button that removes an attachment before sending.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}'**
  String chatAttachRemove(String name);

  /// Shown when the user picks more attachments than one message can carry.
  ///
  /// In en, this message translates to:
  /// **'A message can carry {count} attachments at most.'**
  String chatAttachTooMany(int count);

  /// Shown when a picked file is over the size limit, even after a photo was made smaller.
  ///
  /// In en, this message translates to:
  /// **'{name} is too big to send (the limit is {limit}).'**
  String chatAttachTooLarge(String name, String limit);

  /// Shown when the photos of one message together are over the request size Hermes takes.
  ///
  /// In en, this message translates to:
  /// **'These photos are too big to send together. Send the rest in another message.'**
  String get chatAttachImagesTooLarge;

  /// Shown when a picked file cannot be read.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read {name}.'**
  String chatAttachUnreadable(String name);

  /// Shown when the photo, camera or file picker fails to open (often a denied permission).
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open the picker. Check botbotbot\'s permissions in system settings.'**
  String get chatAttachPickFailed;

  /// Shown instead of an image of a sent message whose local copy is gone.
  ///
  /// In en, this message translates to:
  /// **'This attachment is no longer on this phone.'**
  String get chatAttachmentMissing;

  /// A file size in bytes.
  ///
  /// In en, this message translates to:
  /// **'{size} B'**
  String chatFileSizeBytes(String size);

  /// A file size in kilobytes.
  ///
  /// In en, this message translates to:
  /// **'{size} KB'**
  String chatFileSizeKb(String size);

  /// A file size in megabytes.
  ///
  /// In en, this message translates to:
  /// **'{size} MB'**
  String chatFileSizeMb(String size);

  /// In the queue panel: how many attachments a queued message carries.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 attachment} other{{count} attachments}}'**
  String chatQueuedAttachments(int count);

  /// Busy sheet: why Redirect is unavailable for a message with attachments.
  ///
  /// In en, this message translates to:
  /// **'A message with attachments can only be queued'**
  String get chatBusyRedirectNoAttachments;

  /// Tooltip of the composer microphone button.
  ///
  /// In en, this message translates to:
  /// **'Voice input'**
  String get chatVoice;

  /// Composer while recording a voice message; time is elapsed m:ss.
  ///
  /// In en, this message translates to:
  /// **'Recording {time}'**
  String chatVoiceRecording(String time);

  /// Tooltip of the button that stops recording and turns it into text.
  ///
  /// In en, this message translates to:
  /// **'Turn into text'**
  String get chatVoiceDone;

  /// Tooltip of the button that throws a recording away.
  ///
  /// In en, this message translates to:
  /// **'Cancel recording'**
  String get chatVoiceCancel;

  /// Composer while the recording is transcribed.
  ///
  /// In en, this message translates to:
  /// **'Turning speech into text…'**
  String get chatVoiceTranscribing;

  /// Shown when microphone permission was denied.
  ///
  /// In en, this message translates to:
  /// **'Allow the microphone for botbotbot in system settings to talk to your bot.'**
  String get chatVoiceNoPermission;

  /// Shown when the recorder fails to start.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t start recording.'**
  String get chatVoiceStartFailed;

  /// Shown when the transcript of a recording is empty.
  ///
  /// In en, this message translates to:
  /// **'Didn\'t catch anything. Try again a little closer to the phone.'**
  String get chatVoiceNothingHeard;

  /// Shown when transcription fails without a reason from the server.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t turn the recording into text.'**
  String get chatVoiceFailed;

  /// Shown when a recording reached its length limit and was stopped.
  ///
  /// In en, this message translates to:
  /// **'Recording stopped at {minutes} minutes.'**
  String chatVoiceLimit(int minutes);

  /// Title of the sheet shown when the bot machine has speech to text turned off.
  ///
  /// In en, this message translates to:
  /// **'Speech to text is off'**
  String get chatVoiceOffTitle;

  /// Body of the sheet when speech to text is turned off.
  ///
  /// In en, this message translates to:
  /// **'{bot}\'s machine has speech to text turned off (stt.enabled in its config). Turn it on in Config to talk instead of typing.'**
  String chatVoiceOffMessage(String bot);

  /// Title of the sheet shown when no speech-to-text provider can run on the bot machine.
  ///
  /// In en, this message translates to:
  /// **'Speech to text is not set up'**
  String get chatVoiceNotSetUpTitle;

  /// Body of the sheet when no speech-to-text provider is set up.
  ///
  /// In en, this message translates to:
  /// **'{bot}\'s machine has no speech-to-text provider it can use. Add a key for one (such as OpenAI, Groq or Mistral) in API keys, or install local Whisper on the machine.'**
  String chatVoiceNotSetUpMessage(String bot);

  /// Button that opens Settings, Models, API keys.
  ///
  /// In en, this message translates to:
  /// **'API keys'**
  String get chatVoiceOpenKeys;

  /// Button that opens Settings, Config.
  ///
  /// In en, this message translates to:
  /// **'Config'**
  String get chatVoiceOpenConfig;

  /// Button that closes the voice setup sheet.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get chatVoiceNotNow;

  /// Tooltip of the button that reads a bot reply aloud.
  ///
  /// In en, this message translates to:
  /// **'Read aloud'**
  String get chatReadAloud;

  /// Tooltip of the button that stops reading a reply aloud.
  ///
  /// In en, this message translates to:
  /// **'Stop reading'**
  String get chatReadAloudStop;

  /// Tooltip while the audio of a reply is on its way.
  ///
  /// In en, this message translates to:
  /// **'Getting the audio…'**
  String get chatReadAloudLoading;

  /// Title of the sheet shown when text to speech cannot run on the bot machine.
  ///
  /// In en, this message translates to:
  /// **'Read aloud is not set up'**
  String get chatReadAloudOffTitle;

  /// Body of the sheet when text to speech is not available.
  ///
  /// In en, this message translates to:
  /// **'{bot}\'s machine has no text-to-speech provider it can use. Add a key for one (such as OpenAI or ElevenLabs) in API keys, or set tts.provider in its config (Edge needs no key).'**
  String chatReadAloudOffMessage(String bot);

  /// Shown when Read aloud fails without a reason from the server.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read this aloud.'**
  String get chatReadAloudFailed;

  /// Label of the block showing what a tool was asked (its command or arguments), in a turn's activity.
  ///
  /// In en, this message translates to:
  /// **'Input'**
  String get chatToolInput;

  /// Label of the block showing what a tool answered, in a turn's activity.
  ///
  /// In en, this message translates to:
  /// **'Output'**
  String get chatToolOutput;

  /// Button under a folded tool output: shows the rest.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Show 1 more line} other{Show {count} more lines}}'**
  String chatToolShowAll(int count);

  /// Accessibility hint of a tool row that opens its details.
  ///
  /// In en, this message translates to:
  /// **'Show input and output'**
  String get chatToolShowDetails;

  /// Title of the screen listing a bot's conversations from other places (Telegram, Slack, the command line, scheduled runs).
  ///
  /// In en, this message translates to:
  /// **'Other conversations'**
  String get otherChatsTitle;

  /// Tooltip of the threads screen button that opens the bot's conversations from other places.
  ///
  /// In en, this message translates to:
  /// **'Other conversations'**
  String get otherChatsAction;

  /// Note at the top of the list of a bot's conversations from other places.
  ///
  /// In en, this message translates to:
  /// **'What {bot} talked about outside the app: on messaging apps, the command line and in scheduled runs. Read them here; to follow one up, continue it in a side chat.'**
  String otherChatsAbout(String bot);

  /// Empty state title: the bot has no conversations outside the app.
  ///
  /// In en, this message translates to:
  /// **'No other conversations'**
  String get otherChatsEmptyTitle;

  /// Empty state message of the list of a bot's conversations from other places.
  ///
  /// In en, this message translates to:
  /// **'When {bot} talks on Telegram, Slack, the command line or in scheduled runs, those conversations show up here.'**
  String otherChatsEmptyMessage(String bot);

  /// Button at the end of the list of other conversations: loads the next page.
  ///
  /// In en, this message translates to:
  /// **'Show more'**
  String get otherChatsMore;

  /// Where a conversation happened, from Hermes's session source. Brand names stay as they are.
  ///
  /// In en, this message translates to:
  /// **'{source, select, acp{Editor} bluebubbles{iMessage} cli{Command line} codex{Codex} cron{Scheduled task} desktop{Hermes desktop} dingtalk{DingTalk} discord{Discord} email{Email} feishu{Feishu} google_chat{Google Chat} googlechat{Google Chat} homeassistant{Home Assistant} irc{IRC} kanban{Kanban} line{LINE} local{This machine} matrix{Matrix} mattermost{Mattermost} ntfy{ntfy} oneshot{One-off run} qqbot{QQ} signal{Signal} simplex{SimpleX Chat} slack{Slack} sms{SMS} teams{Microsoft Teams} telegram{Telegram} tui{Terminal} webhook{Webhook} wecom{WeCom} weixin{WeChat} whatsapp{WhatsApp} whatsapp_cloud{WhatsApp} other{Elsewhere}}'**
  String otherChatSource(String source);

  /// How many messages a conversation from another place has.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 message} other{{count} messages}}'**
  String otherChatMessages(int count);

  /// Note at the bottom of a conversation from another place, above Continue in a side chat.
  ///
  /// In en, this message translates to:
  /// **'This conversation happened on {source}. A reply from the app would not reach it there, so it is read-only here.'**
  String otherChatReadOnly(String source);

  /// Button under a conversation from another place: starts a new side chat about it.
  ///
  /// In en, this message translates to:
  /// **'Continue in a side chat'**
  String get otherChatContinue;

  /// Text a side chat started from another conversation begins with, for the person to finish.
  ///
  /// In en, this message translates to:
  /// **'About our {source} conversation “{title}”: '**
  String otherChatContinueDraft(String source, String title);

  /// A conversation from another place has no messages Hermes can show.
  ///
  /// In en, this message translates to:
  /// **'No messages to show'**
  String get otherChatEmpty;

  /// Note at the top of a long conversation from another place: older messages are not shown.
  ///
  /// In en, this message translates to:
  /// **'Showing the last {count} messages.'**
  String otherChatLastRows(int count);

  /// Tooltip of the composer pill that shows and changes the model a chat uses.
  ///
  /// In en, this message translates to:
  /// **'Model for this chat'**
  String get chatModelPill;

  /// Title of the model picker opened from a chat.
  ///
  /// In en, this message translates to:
  /// **'Model for this chat'**
  String get chatModelPickTitle;

  /// First row of a chat's model picker: the chat uses its bot's model, named.
  ///
  /// In en, this message translates to:
  /// **'Same as the bot ({model})'**
  String chatModelSameAsBot(String model);

  /// First row of a chat's model picker when the bot's model is unknown.
  ///
  /// In en, this message translates to:
  /// **'Same as the bot'**
  String get chatModelSameAsBotNoModel;

  /// Composer pill showing a chat's reasoning effort; level is already translated (Off, Low, High, Bot's default).
  ///
  /// In en, this message translates to:
  /// **'Reasoning: {level}'**
  String chatReasoningPill(String level);

  /// Tooltip of the composer pill that changes a chat's reasoning effort.
  ///
  /// In en, this message translates to:
  /// **'Reasoning effort for this chat'**
  String get chatReasoningPillTooltip;

  /// A reasoning effort level, from Hermes's names.
  ///
  /// In en, this message translates to:
  /// **'{level, select, none{Off} minimal{Minimal} low{Low} medium{Medium} high{High} xhigh{Extra high} max{Max} ultra{Ultra} other{{level}}}'**
  String chatReasoningLevel(String level);

  /// Reasoning effort when the chat uses its bot's setting.
  ///
  /// In en, this message translates to:
  /// **'Bot\'s default'**
  String get chatReasoningDefault;

  /// Title of the sheet that changes a chat's reasoning effort.
  ///
  /// In en, this message translates to:
  /// **'Reasoning effort'**
  String get chatReasoningTitle;

  /// Note under the title of the reasoning effort sheet.
  ///
  /// In en, this message translates to:
  /// **'How long the model thinks before it answers. More is slower and costs more. Applies from the next message.'**
  String get chatReasoningAbout;

  /// First row of the reasoning effort sheet: the chat uses the bot's setting.
  ///
  /// In en, this message translates to:
  /// **'Same as the bot'**
  String get chatReasoningSameAsBot;

  /// Snackbar after a chat's model or reasoning effort changed.
  ///
  /// In en, this message translates to:
  /// **'Applies from the next message'**
  String get chatSettingsSaved;

  /// Slash command /new in the composer's suggestions.
  ///
  /// In en, this message translates to:
  /// **'Start a new side chat'**
  String get slashNew;

  /// Slash command /model in the composer's suggestions.
  ///
  /// In en, this message translates to:
  /// **'Change this chat\'s model'**
  String get slashModel;

  /// Slash command /reasoning in the composer's suggestions.
  ///
  /// In en, this message translates to:
  /// **'Set how long the model thinks (off, low, medium, high…)'**
  String get slashReasoning;

  /// Slash command /stop in the composer's suggestions, while the bot replies.
  ///
  /// In en, this message translates to:
  /// **'Stop the reply'**
  String get slashStop;

  /// Slash command /queue in the composer's suggestions, while the bot replies.
  ///
  /// In en, this message translates to:
  /// **'Send a message after the reply'**
  String get slashQueue;

  /// Slash command /steer in the composer's suggestions, while the bot replies.
  ///
  /// In en, this message translates to:
  /// **'Redirect the reply with a message'**
  String get slashSteer;

  /// Slash command /title in the composer's suggestions, in a side chat.
  ///
  /// In en, this message translates to:
  /// **'Rename this chat'**
  String get slashTitle;

  /// Slash command /skills in the composer's suggestions.
  ///
  /// In en, this message translates to:
  /// **'See and turn on the bot\'s skills'**
  String get slashSkills;

  /// What /reasoning takes after it, shown as <level>.
  ///
  /// In en, this message translates to:
  /// **'level'**
  String get slashArgLevel;

  /// What /queue and /steer take after them, shown as <message>.
  ///
  /// In en, this message translates to:
  /// **'message'**
  String get slashArgMessage;

  /// What /title takes after it, shown as <name>.
  ///
  /// In en, this message translates to:
  /// **'name'**
  String get slashArgName;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
