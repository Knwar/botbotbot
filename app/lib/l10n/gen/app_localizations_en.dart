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

  @override
  String get tasksLoading => 'Loading…';

  @override
  String get tasksClose => 'Close';

  @override
  String get tasksNewTitle => 'New task';

  @override
  String get tasksEditTitle => 'Edit task';

  @override
  String get tasksFor => 'for';

  @override
  String tasksPromptLabel(String bot) {
    return 'What should $bot do?';
  }

  @override
  String get tasksPromptHelp =>
      'Each run starts fresh, so write it to stand alone.';

  @override
  String get tasksNameLabel => 'Name';

  @override
  String get tasksNameHint => 'Optional: the start of the task is used';

  @override
  String get tasksWhen => 'When';

  @override
  String get tasksOnce => 'Once';

  @override
  String get tasksRepeating => 'Repeating';

  @override
  String get tasksPresetHours => 'Every few hours';

  @override
  String get tasksPresetDaily => 'Every day';

  @override
  String get tasksPresetWeekdays => 'Weekdays';

  @override
  String get tasksPresetWeekly => 'Weekly';

  @override
  String get tasksPresetCustom => 'Custom';

  @override
  String tasksEveryHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Every $count hours',
      one: 'Every hour',
    );
    return '$_temp0';
  }

  @override
  String get tasksLessOften => 'Less often';

  @override
  String get tasksMoreOften => 'More often';

  @override
  String get tasksPickTime => 'Change the time';

  @override
  String get tasksCustomHint => '0 8 * * 1';

  @override
  String get tasksCustomHelp =>
      'A cron expression, or for example \"every 30m\"';

  @override
  String tasksInMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'In $count minutes',
      one: 'In 1 minute',
    );
    return '$_temp0';
  }

  @override
  String tasksInHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'In $count hours',
      one: 'In 1 hour',
    );
    return '$_temp0';
  }

  @override
  String get tasksOnceAt => 'At a time…';

  @override
  String get tasksOncePick => 'Pick a day and time';

  @override
  String get tasksTimeZone => 'Time zone';

  @override
  String get tasksTimeZoneMachine => 'The machine\'s';

  @override
  String get tasksTimeZoneHelp =>
      'A zone like Europe/Paris. Leave empty for the machine\'s.';

  @override
  String get tasksReportTo => 'Report to';

  @override
  String get tasksReportThread => 'Its own thread';

  @override
  String get tasksRecommended => 'Recommended';

  @override
  String tasksReportChat(String bot) {
    return '$bot\'s Bot Chat';
  }

  @override
  String get tasksNotify => 'Notify me';

  @override
  String get tasksNotifyChanges => 'Only on changes';

  @override
  String get tasksNotifyAlways => 'Every run';

  @override
  String get tasksNotifyNever => 'Never';

  @override
  String get tasksModel => 'Model';

  @override
  String tasksModelFollows(String bot) {
    return 'Follows $bot';
  }

  @override
  String tasksModelFollow(String bot) {
    return 'Follow $bot\'s model';
  }

  @override
  String get tasksModelSheetTitle => 'Model for this task';

  @override
  String get tasksModelsNone =>
      'No provider has models yet. Set one up in Settings › Models.';

  @override
  String get tasksRunOnceNow => 'Run once now';

  @override
  String get tasksSave => 'Save task';

  @override
  String get tasksSaveFailed => 'Could not save the task. Try again.';

  @override
  String get tasksToday => 'Today';

  @override
  String get tasksYesterday => 'Yesterday';

  @override
  String get tasksTomorrow => 'Tomorrow';

  @override
  String tasksDayTime(String day, String time) {
    return '$day $time';
  }

  @override
  String get tasksNextRunToday => 'Next run today';

  @override
  String get tasksNextRunTomorrow => 'Next run tomorrow';

  @override
  String tasksNextRunOn(String day) {
    return 'Next run $day';
  }

  @override
  String tasksNextRunTodayAt(String time) {
    return 'Next run today at $time';
  }

  @override
  String tasksNextRunTomorrowAt(String time) {
    return 'Next run tomorrow at $time';
  }

  @override
  String tasksNextRunOnAt(String day, String time) {
    return 'Next run $day at $time';
  }

  @override
  String tasksDurationSeconds(int count) {
    return '$count s';
  }

  @override
  String tasksDurationMinutes(int count) {
    return '$count min';
  }

  @override
  String tasksDurationHours(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String tasksScheduleOnce(String when) {
    return 'once, $when';
  }

  @override
  String tasksScheduleHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'every $count hours',
      one: 'every hour',
    );
    return '$_temp0';
  }

  @override
  String tasksScheduleDaily(String time) {
    return 'every day at $time';
  }

  @override
  String tasksScheduleWeekdays(String time) {
    return 'weekdays at $time';
  }

  @override
  String tasksScheduleWeekly(String day, String time) {
    return 'every $day at $time';
  }

  @override
  String tasksJoin(String first, String second) {
    return '$first · $second';
  }

  @override
  String tasksRunRunning(String time) {
    return '$time · Running';
  }

  @override
  String tasksRunStep(String time, int step, int steps) {
    return '$time · Step $step of $steps';
  }

  @override
  String tasksRunDone(String time, String duration) {
    return '$time · Done in $duration';
  }

  @override
  String tasksRunDoneShort(String time) {
    return '$time · Done';
  }

  @override
  String tasksRunFailed(String time) {
    return '$time · Failed';
  }

  @override
  String get tasksRunFailedNoError => 'The run did not finish.';

  @override
  String tasksRunSilent(String time) {
    return '$time · Nothing new';
  }

  @override
  String get tasksRunSilentBody => 'Nothing changed, so no ping.';

  @override
  String get tasksRetry => 'Retry';

  @override
  String get tasksRunNow => 'Run now';

  @override
  String get tasksRunQueued => 'Starting within a minute.';

  @override
  String get tasksPause => 'Pause';

  @override
  String get tasksResume => 'Resume';

  @override
  String get tasksEdit => 'Edit';

  @override
  String get tasksMore => 'More';

  @override
  String get tasksDelete => 'Delete task';

  @override
  String tasksDeleteTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get tasksDeleteMessage =>
      'Its schedule stops for good. This can\'t be undone.';

  @override
  String get tasksDeleteConfirm => 'Delete';

  @override
  String get tasksActionFailed => 'That didn\'t work. Try again.';

  @override
  String get tasksRunningNow => 'Running now';

  @override
  String get tasksPaused => 'Paused';

  @override
  String tasksRunsSoFar(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count runs so far',
      one: '1 run so far',
      zero: 'No runs yet',
    );
    return '$_temp0';
  }

  @override
  String get tasksNoRunsTitle => 'No runs yet';

  @override
  String get tasksNoRunsMessage => 'Run it now, or wait for its next run.';

  @override
  String get tasksFollowUp => 'Follow-up';

  @override
  String get tasksReplyHint => 'Reply about this task';

  @override
  String get tasksSend => 'Send';

  @override
  String get tasksFollowUpFailed =>
      'Could not start the conversation. Try again.';

  @override
  String tasksFollowUpPreamble(String name, String text) {
    return 'About my task \"$name\":\n\n$text';
  }

  @override
  String tasksFollowUpPreambleResult(String name, String result, String text) {
    return 'About my task \"$name\". Its latest result:\n$result\n\n$text';
  }

  @override
  String get tasksActivityLoading => 'Loading activity…';

  @override
  String get tasksActivityErrorTitle => 'Could not load activity';

  @override
  String get tasksActivityEmptyTitle => 'Nothing scheduled';

  @override
  String get tasksActivityEmptyMessage =>
      'Give a bot a task from its chat. Its runs show up here.';

  @override
  String tasksActivityNeedsYou(int count) {
    return 'Needs you · $count';
  }

  @override
  String tasksActivityRunning(int count) {
    return 'Running · $count';
  }

  @override
  String get tasksActivityUpNext => 'Up next';

  @override
  String get tasksActivityRecent => 'Recent';

  @override
  String tasksActivityStep(int step, int steps) {
    return 'Step $step of $steps';
  }

  @override
  String get tasksActivityJustStarted => 'Just started';

  @override
  String tasksActivityStartedMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Started $count min ago',
      one: 'Started 1 min ago',
    );
    return '$_temp0';
  }

  @override
  String tasksActivityStartedHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Started $count h ago',
      one: 'Started 1 h ago',
    );
    return '$_temp0';
  }

  @override
  String get tasksActivityDone => 'Done';

  @override
  String get tasksActivityFailed => 'Failed';

  @override
  String get tasksActivityNothingNew => 'Nothing new';

  @override
  String get tasksNotificationTitle => 'A task has news';

  @override
  String get tasksNotificationBody => 'Tap to see the result.';

  @override
  String get controlCancel => 'Cancel';

  @override
  String get controlSave => 'Save';

  @override
  String get controlDone => 'Done';

  @override
  String get controlBack => 'Back';

  @override
  String get controlCopy => 'Copy';

  @override
  String get controlCopied => 'Copied';

  @override
  String get controlChangeFailed => 'Couldn\'t make that change. Try again.';

  @override
  String get controlLoadFailed => 'Couldn\'t load this.';

  @override
  String controlBullet(String text) {
    return '• $text';
  }

  @override
  String controlJobs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count jobs',
      one: '1 job',
      zero: 'No jobs',
    );
    return '$_temp0';
  }

  @override
  String get controlRestart => 'Restart';

  @override
  String get controlRestartTitle => 'Restart the gateway?';

  @override
  String get controlRestartMessage =>
      'Bots finish what they are doing first, then the gateway restarts. Chats reconnect on their own.';

  @override
  String get controlRestarting => 'Gateway restarting';

  @override
  String get controlSettingsHermes => 'Hermes';

  @override
  String get controlSettingsModels => 'Models and providers';

  @override
  String get controlSettingsSkills => 'Skills, plugins and MCP';

  @override
  String controlSettingsSkillsOn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count skills on',
      one: '1 skill on',
      zero: 'None on',
    );
    return '$_temp0';
  }

  @override
  String get controlSettingsConnections => 'Connections';

  @override
  String get controlSettingsNone => 'None';

  @override
  String get controlSettingsKeys => 'API keys';

  @override
  String controlSettingsKeysStored(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stored',
      one: '1 stored',
      zero: 'None stored',
    );
    return '$_temp0';
  }

  @override
  String get controlSettingsMemory => 'Memory';

  @override
  String get controlSettingsMemoryValue => 'Per bot';

  @override
  String get controlSettingsConfig => 'config.yaml';

  @override
  String get controlSettingsConfigValue => 'Edit';

  @override
  String get controlSettingsGateway => 'Gateway and scheduler';

  @override
  String get controlSettingsThisApp => 'This app';

  @override
  String get controlSettingsAppearance => 'Appearance and app lock';

  @override
  String get controlSettingsAbout => 'About';

  @override
  String get controlSettingsSwitch => 'Switch';

  @override
  String controlSettingsMachineOnline(String state) {
    String _temp0 = intl.Intl.selectLogic(state, {
      'running': 'Online · gateway running',
      'stopped': 'Online · gateway stopped',
      'starting': 'Online · gateway starting',
      'other': 'Online · gateway $state',
    });
    return '$_temp0';
  }

  @override
  String get controlMemoryPickTitle => 'Whose memory?';

  @override
  String controlTheme(String mode) {
    String _temp0 = intl.Intl.selectLogic(mode, {
      'system': 'System',
      'dark': 'Dark',
      'light': 'Light',
      'other': 'Dark',
    });
    return '$_temp0';
  }

  @override
  String get controlThemeLabel => 'Theme';

  @override
  String get controlLockSection => 'App lock';

  @override
  String get controlLockTitleSetting => 'Lock the app';

  @override
  String get controlLockSubtitle =>
      'Ask for your fingerprint, face or phone PIN to open the app.';

  @override
  String get controlLockAfter => 'Lock again after';

  @override
  String controlLockAfterMinutes(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes min',
      one: '1 min',
      zero: 'Right away',
    );
    return '$_temp0';
  }

  @override
  String get controlLockUnavailable => 'Set a screen lock on this phone first.';

  @override
  String get controlLockReason => 'Unlock botbotbot';

  @override
  String get controlLockTitle => 'botbotbot is locked';

  @override
  String get controlLockUnlock => 'Unlock';

  @override
  String get controlMachinesTitle => 'Machines';

  @override
  String get controlMachineActive => 'Active';

  @override
  String get controlMachineChecking => 'Checking…';

  @override
  String get controlMachineOnline => 'Online';

  @override
  String controlMachineOnlineBots(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Online · $count bots',
      one: 'Online · 1 bot',
    );
    return '$_temp0';
  }

  @override
  String get controlMachineOffline => 'Offline';

  @override
  String get controlMachineUnreachable => 'Can\'t reach the machine';

  @override
  String get controlMachineSignedOut => 'Signed out · pair again';

  @override
  String get controlMachineSwitching => 'Switching…';

  @override
  String controlMachineSwitched(String name) {
    return 'Now using $name';
  }

  @override
  String get controlMachineMenu => 'Machine options';

  @override
  String get controlMachineForget => 'Forget this machine';

  @override
  String controlMachineForgetTitle(String name) {
    return 'Forget $name?';
  }

  @override
  String get controlMachineForgetMessage =>
      'This phone is removed from the machine (when it answers) and from this list. Your bots stay on the machine; pair again to use them.';

  @override
  String get controlMachinePairAgain => 'Pair again';

  @override
  String get controlMachineAdd => 'Add a machine';

  @override
  String controlMachineOn(String name) {
    return 'On $name';
  }

  @override
  String get controlGateway => 'Gateway';

  @override
  String controlGatewayState(String state) {
    String _temp0 = intl.Intl.selectLogic(state, {
      'running': 'Running',
      'stopped': 'Stopped',
      'starting': 'Starting',
      'other': '$state',
    });
    return '$_temp0';
  }

  @override
  String get controlScheduler => 'Scheduler';

  @override
  String controlSchedulerOn(String jobs, int seconds) {
    return '$jobs · checks every $seconds s';
  }

  @override
  String get controlSchedulerOff => 'Off · tasks are paused';

  @override
  String get controlSchedulerOffTitle => 'Turn the scheduler off?';

  @override
  String get controlSchedulerOffMessage =>
      'Every running task is paused. Turning it on again resumes only those, not the ones you paused yourself.';

  @override
  String get controlSchedulerOffConfirm => 'Turn off';

  @override
  String get controlHealth => 'Health check';

  @override
  String get controlHealthRun => 'Run';

  @override
  String get controlHealthRunning => 'Checking…';

  @override
  String get controlHealthNever => 'Not run yet';

  @override
  String controlHealthPassed(String time) {
    return 'All checks passed at $time';
  }

  @override
  String controlHealthIssues(int count, String time) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count issues found at $time',
      one: '1 issue found at $time',
    );
    return '$_temp0';
  }

  @override
  String get controlHealthIssuesHeader => 'Issues';

  @override
  String get controlHermesVersion => 'Hermes version';

  @override
  String get controlLogs => 'Logs';

  @override
  String controlLogsFile(String file) {
    String _temp0 = intl.Intl.selectLogic(file, {
      'agent': 'Agent',
      'errors': 'Errors',
      'gateway': 'Gateway',
      'other': '$file',
    });
    return '$_temp0';
  }

  @override
  String get controlLogsSearch => 'Search the log';

  @override
  String controlLogsLines(int count) {
    return '$count lines';
  }

  @override
  String get controlLogsLinesTooltip => 'Number of lines';

  @override
  String get controlLogsCopy => 'Copy the log';

  @override
  String get controlLogsCopied => 'Log copied';

  @override
  String get controlLogsRefresh => 'Refresh';

  @override
  String get controlLogsEmpty => 'No lines';

  @override
  String get controlConnectTitle => 'Connect your Hermes';

  @override
  String get controlConnectIntro =>
      'Your bots live on a machine you run. This app is the remote control.';

  @override
  String get controlConnectKnown => 'Your machines';

  @override
  String get controlConnectManual => 'Connect manually';

  @override
  String get controlConnectAnother => 'Add a machine';

  @override
  String get controlConnectUse => 'Use';

  @override
  String get controlConnectAddress => 'Companion address';

  @override
  String get controlConnectAddressHint => 'hermes.your-tailnet.ts.net';

  @override
  String get controlConnectCodeHint => 'From the pair command on the machine';

  @override
  String get controlConnectScan => 'Scan pairing code';

  @override
  String get controlConnect => 'Connect';

  @override
  String get controlConnectGuide => 'No Hermes yet? Read the setup guide';

  @override
  String get controlConnectGuideTitle => 'Setting up';

  @override
  String get controlConnectGuideBody =>
      'Run Hermes and the botbotbot companion on a machine you own (see the project README). Then pair this phone with it.';

  @override
  String get controlModelsDefault => 'Default model';

  @override
  String controlModelsDefaultLine(String provider, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'used by $count bots',
      one: 'used by 1 bot',
      zero: 'used by no bot',
    );
    return '$provider · $_temp0';
  }

  @override
  String get controlModelsChange => 'Change';

  @override
  String get controlModelsPickDefault => 'Default model';

  @override
  String get controlModelsPickScheduled => 'Model for scheduled tasks';

  @override
  String get controlModelsNoneUsable =>
      'No provider is set up yet. Add a key or sign in first.';

  @override
  String get controlModelsScheduled => 'Scheduled tasks use';

  @override
  String get controlModelsScheduledDefault => 'The default';

  @override
  String get controlModelsScheduledPinned => 'A pinned model';

  @override
  String controlModelsPinnedTo(String model) {
    return 'Pinned to $model';
  }

  @override
  String get controlModelsProviders => 'Providers';

  @override
  String get controlModelsOtherBots => 'Bots on a different model';

  @override
  String get controlModelsKeysNote =>
      'Keys stay in .env on the machine. The app only shows whether one is set.';

  @override
  String controlProviderConnected(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Connected · $count models',
      one: 'Connected · 1 model',
      zero: 'Connected',
    );
    return '$_temp0';
  }

  @override
  String get controlProviderUnreachable => 'Can\'t reach it';

  @override
  String get controlProviderKeySaved => 'Key saved';

  @override
  String get controlProviderNotSetUp => 'Not set up';

  @override
  String get controlProviderSignedIn => 'Signed in';

  @override
  String get controlProviderNotSignedIn => 'Not signed in';

  @override
  String get controlProviderAdd => 'Add';

  @override
  String get controlProviderSignIn => 'Sign in';

  @override
  String get controlKeySet => 'Set';

  @override
  String get controlKeyReplace => 'Replace';

  @override
  String get controlKeyClear => 'Clear';

  @override
  String controlKeySetLine(String description) {
    return 'Set · $description';
  }

  @override
  String controlKeyNotSetLine(String description) {
    return 'Not set · $description';
  }

  @override
  String controlKeyDialogTitle(String name) {
    return 'Set $name';
  }

  @override
  String get controlKeyValueLabel => 'Value';

  @override
  String get controlKeyDialogNote =>
      'Saved in .env for every bot on the machine. It is never shown again.';

  @override
  String controlKeySaved(String name) {
    return '$name saved';
  }

  @override
  String controlKeyCleared(String name) {
    return '$name cleared';
  }

  @override
  String controlKeyClearTitle(String name) {
    return 'Clear $name?';
  }

  @override
  String get controlKeyClearMessage =>
      'It is removed from every bot on the machine. Providers that need it stop working.';

  @override
  String controlKeysShowAdvanced(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Show $count more keys',
      one: 'Show 1 more key',
    );
    return '$_temp0';
  }

  @override
  String get controlKeysHideAdvanced => 'Show fewer keys';

  @override
  String controlSignInTitle(String provider) {
    return 'Sign in to $provider';
  }

  @override
  String get controlSignInStep1 => 'Open this page (on any device):';

  @override
  String get controlSignInStep2 => 'And enter this code:';

  @override
  String get controlSignInWaiting => 'Waiting for you to finish…';

  @override
  String get controlSignInExpired => 'The code expired. Try again.';

  @override
  String get controlSignInFailed =>
      'The sign-in didn\'t go through. Try again.';

  @override
  String controlSignInDone(String provider) {
    return 'Signed in to $provider';
  }

  @override
  String get controlCapTitle => 'Skills and tools';

  @override
  String get controlCapSkills => 'Skills';

  @override
  String get controlCapPlugins => 'Plugins';

  @override
  String get controlCapMcp => 'MCP servers';

  @override
  String get controlCapAllBots => 'All bots';

  @override
  String controlCapBotOnly(String name) {
    return '$name only';
  }

  @override
  String get controlCapSearch => 'Search skills';

  @override
  String controlCapOnFor(String names) {
    return 'Off for some · on for $names';
  }

  @override
  String get controlCapNoSkills => 'No skills on this machine';

  @override
  String get controlCapNoMatch => 'Nothing matches';

  @override
  String get controlCapNoPlugins => 'No plugins on this machine';

  @override
  String get controlCapNoMcp => 'No MCP servers on this machine';

  @override
  String get controlCapNeedsAuth => 'Needs a sign-in on the machine';

  @override
  String controlCapTools(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tools',
      one: '1 tool',
    );
    return '$_temp0';
  }

  @override
  String get controlCapRestartNeeded =>
      'Restart the gateway to apply the change.';

  @override
  String get controlMcpTest => 'Test';

  @override
  String controlMcpTestOk(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Connected · $count tools',
      one: 'Connected · 1 tool',
    );
    return '$_temp0';
  }

  @override
  String get controlMcpTestFailed => 'Couldn\'t connect';

  @override
  String get controlMcpTestNoDetail => 'The server gave no reason.';

  @override
  String get controlHubBrowse => 'Browse the skills hub';

  @override
  String get controlHubTitle => 'Skills hub';

  @override
  String get controlHubSearch => 'Search the hub';

  @override
  String get controlHubInstall => 'Install';

  @override
  String controlHubInstalling(String name) {
    return 'Installing $name. It shows in the list when done.';
  }

  @override
  String controlConfigOn(String machine) {
    return 'on $machine';
  }

  @override
  String get controlConfigProfile => 'Profile';

  @override
  String get controlConfigNoIssues => 'No problems found';

  @override
  String controlConfigIssues(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count problems',
      one: '1 problem',
    );
    return '$_temp0';
  }

  @override
  String controlConfigIssueLine(String severity, String message) {
    return '$severity: $message';
  }

  @override
  String get controlConfigUnsaved => 'Unsaved changes';

  @override
  String get controlConfigHistory => 'History';

  @override
  String get controlConfigHistoryEmpty => 'No earlier versions';

  @override
  String get controlConfigHistoryEmptyMessage =>
      'A version is kept each time you save from the app.';

  @override
  String controlConfigRevisionSize(int bytes) {
    return '$bytes bytes';
  }

  @override
  String get controlConfigRestore => 'Restore into the editor';

  @override
  String controlConfigSecretsNote(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count secrets show as <kept on the machine>: leave them where they are to keep them. Change keys under API keys.',
      one: '1 secret shows as <kept on the machine>: leave it where it is to keep it. Change keys under API keys.',
      zero: 'Secrets are kept out of this file. Change them under API keys.',
    );
    return '$_temp0';
  }

  @override
  String get controlConfigCommentsNote =>
      'Hermes rewrites the file when it saves: comments and formatting are not kept.';

  @override
  String get controlConfigRestartAfter => 'Restart the gateway after saving';

  @override
  String get controlConfigRevert => 'Revert';

  @override
  String get controlConfigSaveRestart => 'Save and restart gateway';

  @override
  String get controlConfigSaved => 'Saved';

  @override
  String get controlConfigSavedRestart => 'Saved · gateway restarting';

  @override
  String get controlConfigNotSaved => 'Not saved';

  @override
  String controlConfigInvalidYaml(String detail) {
    return 'The text is not valid YAML. $detail';
  }

  @override
  String get controlConfigSecretMoved =>
      'A <kept on the machine> value was moved or changed. Put it back where it was, or set the key under API keys.';

  @override
  String get controlConfigDiscardTitle => 'Discard your changes?';

  @override
  String get controlConfigDiscardMessage =>
      'The edits to config.yaml are not saved.';

  @override
  String get controlConfigDiscard => 'Discard';
}
