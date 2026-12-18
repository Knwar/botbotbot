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
  String get notificationFailureBody =>
      'A task did not finish. Tap to see what happened.';

  @override
  String get notificationChannelMessages => 'Messages from your bot';

  @override
  String get notificationMessageTitle => 'Your bot sent you a message';

  @override
  String get notificationMessageBody => 'Tap to read it in the chat.';

  @override
  String get notificationTestTitle => 'Push works';

  @override
  String get notificationTestBody =>
      'This phone gets notifications from your server.';

  @override
  String get notificationActionAllowOnce => 'Allow once';

  @override
  String get notificationActionDeny => 'Deny';

  @override
  String get notificationOutcomeAllowed => 'Allowed once';

  @override
  String get notificationOutcomeDenied => 'Denied';

  @override
  String get notificationOutcomeAlreadyAnswered => 'Already answered';

  @override
  String get notificationOutcomeExpired => 'Expired: open to retry';

  @override
  String get notificationOutcomeUnreachable =>
      'Couldn\'t reach your server. Tap to open';

  @override
  String get pushSetupTitle => 'Notifications';

  @override
  String get pushSetupIntro =>
      'Get a notification when your bot needs you, even when the app is closed. This uses the ntfy app on your phone and your own server. Nothing goes through anyone else.';

  @override
  String get pushSetupStepInstall => 'Install the ntfy app';

  @override
  String get pushSetupStepInstallMissing =>
      'No ntfy app found. Install ntfy from F-Droid or Google Play, then come back.';

  @override
  String pushSetupStepInstallFound(String name) {
    return 'Found: $name';
  }

  @override
  String get pushSetupStepLogin => 'Log in to your server in ntfy';

  @override
  String get pushSetupStepLoginBody =>
      'In ntfy, open Settings, Manage users, and add this server with the username and password you got when you added this phone on your server.';

  @override
  String pushSetupServer(String url) {
    return 'Server: $url';
  }

  @override
  String get pushSetupStepRegister => 'Turn on notifications';

  @override
  String get pushSetupTurnOn => 'Turn on';

  @override
  String get pushSetupRegistered => 'Turned on';

  @override
  String get pushSetupRegisterFailed =>
      'Could not turn on. Check the ntfy login and try again.';

  @override
  String get pushSetupStepTest => 'Send a test notification';

  @override
  String get pushSetupSendTest => 'Send test';

  @override
  String get pushSetupTestWaiting => 'Waiting for it to arrive...';

  @override
  String get pushSetupTestReceived => 'Test notification received';

  @override
  String get pushSetupTestTimedOut =>
      'It did not arrive. Check the ntfy login and try again.';

  @override
  String get pushSetupTestFailed =>
      'The server could not send it. Turn on notifications first.';

  @override
  String get pushSetupDone => 'Done';

  @override
  String get pushSetupSkip => 'Do this later';

  @override
  String get pushSetupNotAvailable =>
      'Push is not available in this build yet.';

  @override
  String get inboxTitle => 'Inbox';

  @override
  String get inboxEmptyTitle => 'Nothing waiting';

  @override
  String get inboxEmptyMessage =>
      'Approvals and questions from your bots show up here.';

  @override
  String get inboxErrorTitle => 'Could not load the inbox';

  @override
  String get inboxItemNotFound => 'This request is gone.';

  @override
  String get inboxRetryFailed => 'Could not ask again. Try again in a moment.';

  @override
  String get approvalHeading => 'Approval needed';

  @override
  String get approvalHighRiskTitle => 'High risk';

  @override
  String get approvalHighRiskMessage =>
      'This action can change or delete things. Check it before you allow it.';

  @override
  String get approvalAllowOnce => 'Allow once';

  @override
  String get approvalAlwaysAllow => 'Always allow';

  @override
  String get approvalDeny => 'Deny';

  @override
  String get approvalExpired => 'Expired';

  @override
  String get approvalRetry => 'Retry';

  @override
  String get approvalUnanswerable =>
      'This request cannot be answered from your phone. You can run it as a task instead.';

  @override
  String get approvalRunAsTask => 'Run as task';

  @override
  String get approvalAlwaysConfirmTitle => 'Always allow this?';

  @override
  String get approvalAlwaysConfirmBody =>
      'This creates a lasting rule: your bot will not ask again for this kind of action.';

  @override
  String get approvalAlwaysConfirmAction => 'Create rule';

  @override
  String get commonCancel => 'Cancel';

  @override
  String approvalCountdown(String time) {
    return 'Expires in $time';
  }

  @override
  String approvalCountdownSemantics(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'Expires in about $minutes minutes',
      one: 'Expires in about 1 minute',
      zero: 'Expires in less than a minute',
    );
    return '$_temp0';
  }

  @override
  String get approvalResolvedOnce => 'Allowed once';

  @override
  String get approvalResolvedSession => 'Allowed for this session';

  @override
  String get approvalResolvedAlways => 'Always allowed';

  @override
  String get approvalResolvedDeny => 'Denied';

  @override
  String get approvalResolvedElsewhere => 'Answered';

  @override
  String get approvalSuperseded => 'Asked again';

  @override
  String get clarifyHeading => 'Question from your bot';

  @override
  String get clarifyReplyHint => 'Your reply';

  @override
  String get clarifySend => 'Send';

  @override
  String clarifyResolved(String answer) {
    return 'You answered: $answer';
  }

  @override
  String get failureHeading => 'Something failed';

  @override
  String get failureDismiss => 'Dismiss';

  @override
  String get failureDismissed => 'Dismissed';

  @override
  String get approvalInputCommand => 'Command';

  @override
  String get approvalCommandTitle => 'Run this command?';

  @override
  String get approvalInputDescription => 'Details';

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

  @override
  String get chatLoading => 'Opening your chat…';

  @override
  String get chatOfflineTitle => 'You\'re offline';

  @override
  String get chatOfflineMessage =>
      'Check your connection. Messages you write wait here until you are back online.';

  @override
  String get chatErrorTitle => 'Couldn\'t open the chat';

  @override
  String get chatErrorMessage =>
      'Something went wrong talking to your server. Try again.';

  @override
  String get chatNoBotTitle => 'No bot on this server';

  @override
  String get chatNoBotMessage => 'Set up a bot on your server, then come back.';

  @override
  String get chatRetry => 'Try again';

  @override
  String chatComposerHint(String bot) {
    return 'Message $bot';
  }

  @override
  String get chatSend => 'Send';

  @override
  String get chatRunAsTask => 'Run as task';

  @override
  String get chatTaskStarted => 'Started as a task';

  @override
  String chatGreeting(String bot) {
    return 'Hi, I\'m $bot. What can I help you with?';
  }

  @override
  String get chatIntroPrompt =>
      'Please introduce yourself in one or two sentences and tell me what you can help me with.';

  @override
  String get chatChipMorning => 'Morning brief';

  @override
  String get chatPromptMorning =>
      'Give me a brief for this morning: what I should know and do today.';

  @override
  String get chatChipInbox => 'Sort my inbox';

  @override
  String get chatPromptInbox =>
      'Help me sort my inbox: what needs a reply, what can wait?';

  @override
  String get chatChipResearch => 'Research a topic';

  @override
  String get chatPromptResearch =>
      'I\'d like you to research a topic for me. Ask me what it is, then run it as a task.';

  @override
  String get chatMessageFailed => 'Not sent. Tap to try again.';

  @override
  String get chatMessageSending => 'Sending…';

  @override
  String get chatReplyInterrupted => 'This reply was interrupted.';

  @override
  String get chatWorking => 'Working…';

  @override
  String get chatHeaderStatus => 'On your server';

  @override
  String get chatBackHome => 'Home';

  @override
  String get chatActivityThinking => 'Thinking…';

  @override
  String chatActivityUsing(String tool) {
    return '$tool…';
  }

  @override
  String chatActivityThought(int seconds) {
    return 'Thought for ${seconds}s';
  }

  @override
  String chatActivityWorked(int seconds) {
    return 'Worked for ${seconds}s';
  }

  @override
  String chatActivityTools(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count steps',
      one: '1 step',
    );
    return '$_temp0';
  }

  @override
  String get chatActivityShow => 'Show thinking and steps';

  @override
  String get chatActivityPreview =>
      'Partial: the rest arrives when the reply is done.';

  @override
  String get chatActivityFailed => 'Failed';

  @override
  String get chatCopy => 'Copy';

  @override
  String get chatCopied => 'Copied';

  @override
  String chatScheduledLabel(String time) {
    return 'Sent on its own · $time';
  }

  @override
  String get chatRequestApproval => 'Wants to run a command';

  @override
  String get chatRequestClarify => 'Has a question for you';

  @override
  String get chatRequestWaiting => 'Waiting on you';

  @override
  String get chatRequestOpen => 'Review';

  @override
  String toolLabel(String tool, String fallback) {
    String _temp0 = intl.Intl.selectLogic(tool, {
      'terminal': 'Ran a command',
      'web_search': 'Searched the web',
      'web_extract': 'Read a web page',
      'browser': 'Browsed the web',
      'read_file': 'Read a file',
      'write_file': 'Wrote a file',
      'patch': 'Edited a file',
      'search_files': 'Searched files',
      'execute_code': 'Ran code',
      'memory': 'Updated memory',
      'todo': 'Updated the plan',
      'skill_view': 'Checked a skill',
      'skills_list': 'Checked skills',
      'skill_manage': 'Updated a skill',
      'cronjob_manage': 'Updated a routine',
      'cronjob': 'Updated a routine',
      'send_message': 'Sent a message',
      'delegate_task': 'Asked a helper',
      'vision_analyze': 'Looked at an image',
      'clarify': 'Asked you',
      'tool_describe': 'Looked up a tool',
      'other': '$fallback',
    });
    return '$_temp0';
  }

  @override
  String toolLabelLive(String tool, String fallback) {
    String _temp0 = intl.Intl.selectLogic(tool, {
      'terminal': 'Running a command',
      'web_search': 'Searching the web',
      'web_extract': 'Reading a web page',
      'browser': 'Browsing the web',
      'read_file': 'Reading a file',
      'write_file': 'Writing a file',
      'patch': 'Editing a file',
      'search_files': 'Searching files',
      'execute_code': 'Running code',
      'memory': 'Updating memory',
      'todo': 'Planning',
      'skill_view': 'Checking a skill',
      'skills_list': 'Checking skills',
      'skill_manage': 'Updating a skill',
      'cronjob_manage': 'Updating a routine',
      'cronjob': 'Updating a routine',
      'send_message': 'Sending a message',
      'delegate_task': 'Asking a helper',
      'vision_analyze': 'Looking at an image',
      'clarify': 'Asking you',
      'tool_describe': 'Looking up a tool',
      'other': 'Using $fallback',
    });
    return '$_temp0';
  }

  @override
  String get approvalSheetTitle => 'Run this command?';

  @override
  String approvalSheetWaiting(String bot, int minutes) {
    return '$bot is waiting · expires in $minutes min';
  }

  @override
  String approvalSheetWaitingNoExpiry(String bot) {
    return '$bot is waiting';
  }

  @override
  String get approvalSheetRisk =>
      'This can change or delete things, and can\'t be undone.';

  @override
  String approvalSheetWhere(String bot) {
    return 'Runs on your server, in $bot\'s sandbox.';
  }

  @override
  String get homeGreetingMorning => 'Good morning';

  @override
  String get homeGreetingAfternoon => 'Good afternoon';

  @override
  String get homeGreetingEvening => 'Good evening';

  @override
  String homeOnline(String bot) {
    return '$bot is online';
  }

  @override
  String get homeOffline => 'Can\'t reach your server';

  @override
  String get homeWaitingLabel => 'Waiting on you';

  @override
  String homeWaitingMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more',
      one: '1 more',
    );
    return '$_temp0';
  }

  @override
  String get homeComingUp => 'Coming up';

  @override
  String get homeAllRoutines => 'All routines';

  @override
  String homeNoRoutines(String bot) {
    return 'Nothing scheduled. Ask $bot to do something every morning, or remind you later.';
  }

  @override
  String get homeLatest => 'Latest';

  @override
  String get homeNoMessages => 'No messages yet. Say hi.';

  @override
  String homeAsk(String bot) {
    return 'Ask $bot anything';
  }

  @override
  String get routinesTitle => 'Routines';

  @override
  String routinesSubtitle(String bot) {
    return 'What $bot does on its own. Each result arrives as a message in your chat.';
  }

  @override
  String get routinesEmptyTitle => 'No routines yet';

  @override
  String get routinesEmptyMessage =>
      'Ask in chat, for example \"every Monday at 9, list my week\".';

  @override
  String get routinesNew => 'New routine';

  @override
  String get routinesHint =>
      'Or ask in chat: \"every Monday at 9, list my week\"';

  @override
  String get routinesPaused => 'Paused';

  @override
  String routinesNext(String when) {
    return 'Next: $when';
  }

  @override
  String routinesPause(String name) {
    return 'Pause $name';
  }

  @override
  String routinesResume(String name) {
    return 'Resume $name';
  }

  @override
  String get routinesChangeFailed =>
      'Couldn\'t change that routine. Try again.';

  @override
  String get routinesNewPrompt => 'Every ';

  @override
  String get onboardingSteps => 'Connect · Notifications · Say hi';

  @override
  String onboardingStep(int step) {
    return 'Step $step of 3';
  }

  @override
  String get pairingHeadline => 'Meet your bot';

  @override
  String pairingIntro(String command) {
    return 'botbotbot talks to Hermes on your own server. Run $command there and scan the code it shows.';
  }

  @override
  String get pairingPrivacy =>
      'Your messages go only to your server, over Tailscale.';

  @override
  String get pairingLooking => 'Looking for a code…';

  @override
  String get pairingTypeInstead => 'Type the code instead';

  @override
  String get pairingScanInstead => 'Scan a code instead';

  @override
  String routineDaily(String time) {
    return 'Every day · $time';
  }

  @override
  String routineWeekdays(String time) {
    return 'Weekdays · $time';
  }

  @override
  String routineWeekends(String time) {
    return 'Weekends · $time';
  }

  @override
  String routineWeekly(String days, String time) {
    return '$days · $time';
  }

  @override
  String routineMonthly(int day, String time) {
    return 'Day $day of each month · $time';
  }

  @override
  String get routineHourly => 'Every hour';

  @override
  String routineEveryMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Every $count minutes',
      one: 'Every minute',
    );
    return '$_temp0';
  }

  @override
  String routineEveryHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Every $count hours',
      one: 'Every hour',
    );
    return '$_temp0';
  }

  @override
  String routineEveryDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Every $count days',
      one: 'Every day',
    );
    return '$_temp0';
  }

  @override
  String get routineDone => 'Done';

  @override
  String get routineLastFailed => 'Last run failed';

  @override
  String routineToday(String time) {
    return 'Today $time';
  }

  @override
  String routineTomorrow(String time) {
    return 'Tomorrow $time';
  }

  @override
  String get homeSettings => 'Settings';

  @override
  String get homeOpenChat => 'Open chat';

  @override
  String get stateManagementOffTitle => 'Management is off on this machine';

  @override
  String get stateManagementOffMessage =>
      'Set HERMES_DASHBOARD_TOKEN in the server\'s .env and restart the stack to make bots, tasks and settings here.';

  @override
  String get navChats => 'Chats';

  @override
  String get navActivity => 'Activity';

  @override
  String get navSettings => 'Settings';

  @override
  String get screenComingSoon => 'Not built yet';
}
