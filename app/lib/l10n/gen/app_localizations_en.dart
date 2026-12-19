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
  String get homePairButton => 'Add your Hermes machine';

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
      'on': 'On',
      'connecting': 'Connecting…',
      'failed': 'Didn\'t connect, open to retry',
      'off': 'Off',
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
  String get chatLoading => 'Opening your chat…';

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
      'cronjob_manage': 'Updated a task',
      'cronjob': 'Updated a task',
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
      'cronjob_manage': 'Updating a task',
      'cronjob': 'Updating a task',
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
  String get controlMachineSignedOut => 'Signed out · sign in again';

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
      'This phone signs out of the machine (when it answers) and leaves this list. Your bots stay on the machine; sign in again to use them.';

  @override
  String get controlMachinePairAgain => 'Sign in again';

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

  @override
  String get chatsTitle => 'Chats';

  @override
  String get chatsMachine => 'Machine';

  @override
  String get chatsMachineOnline => 'online';

  @override
  String get chatsMachineOffline => 'offline';

  @override
  String get chatsSearchHint => 'Search bots and rooms';

  @override
  String get chatsSearchClear => 'Clear search';

  @override
  String get chatsFilterAll => 'All';

  @override
  String chatsFilterRunning(int count) {
    return 'Running $count';
  }

  @override
  String chatsFilterNeedsYou(int count) {
    return 'Needs you $count';
  }

  @override
  String get chatsFilterRooms => 'Rooms';

  @override
  String get chatsLoading => 'Loading your bots…';

  @override
  String get chatsLoadingShort => 'Loading…';

  @override
  String chatsRunning(String task) {
    return 'Running: $task';
  }

  @override
  String chatsRunningStep(String task, int step, int steps) {
    return 'Running: $task, step $step of $steps';
  }

  @override
  String get chatsNeedsYou => 'Needs you';

  @override
  String chatsYouSaid(String text) {
    return 'You: $text';
  }

  @override
  String chatsAuthorSaid(String author, String text) {
    return '$author: $text';
  }

  @override
  String get chatsSayHi => 'Say hi';

  @override
  String get chatsRoomEmpty => 'No messages yet';

  @override
  String get chatsNewBot => 'New bot';

  @override
  String get chatsNewRoom => 'New room';

  @override
  String get chatsNoRoomsTitle => 'No rooms yet';

  @override
  String get chatsNoRoomsMessage =>
      'A room is a group chat of two to six bots and you.';

  @override
  String chatsNoMatch(String query) {
    return 'Nothing matches “$query”';
  }

  @override
  String get chatsNoneRunning => 'Nothing is running right now';

  @override
  String get chatsNoneWaiting => 'Nothing needs you right now';

  @override
  String get chatsNoBotsTitle => 'No bots on this machine';

  @override
  String get chatsNoBotsMessage => 'Make one to get started.';

  @override
  String get chatsTimeNow => 'now';

  @override
  String get chatsTimeYesterday => 'Yesterday';

  @override
  String get chatsClose => 'Close';

  @override
  String get chatsCreate => 'Create';

  @override
  String get chatsNewBotTitle => 'New bot';

  @override
  String chatsNewBotCreating(String name) {
    return 'Setting up $name. This takes a few seconds.';
  }

  @override
  String get chatsNewBotFailed => 'Couldn\'t make the bot. Try again.';

  @override
  String get chatsNewBotFootnote =>
      'Each bot is its own Hermes profile, with separate memory, skills and keys. Persona and machine are under Advanced.';

  @override
  String get chatsBotName => 'Name';

  @override
  String get chatsBotNameMissing => 'Give it a name.';

  @override
  String get chatsBotRole => 'Role';

  @override
  String get chatsBotRoleHint => 'Research analyst';

  @override
  String get chatsBotId => 'ID';

  @override
  String get chatsBotIdHelp =>
      'Letters, digits, - and _. It can\'t be changed later.';

  @override
  String get chatsBotIdMissing => 'Give it an ID.';

  @override
  String get chatsBotIdInvalid =>
      'Start with a letter or digit; then letters, digits, - and _ (up to 64).';

  @override
  String get chatsBotIdTaken => 'That ID belongs to the main bot.';

  @override
  String get chatsBotWhat => 'What it does';

  @override
  String get chatsBotWhatHint =>
      'Tracks competitors and reports back with sources.';

  @override
  String get chatsStartFrom => 'Start from';

  @override
  String get chatsStartFresh => 'Fresh';

  @override
  String get chatsStartClone => 'Copy a bot';

  @override
  String get chatsStartCloneNote =>
      'The copy gets that bot\'s persona, skills, memory, keys and tools.';

  @override
  String get chatsBotTools => 'Tools it can use';

  @override
  String get chatsToolWeb => 'Web search';

  @override
  String get chatsToolBrowser => 'Browser';

  @override
  String get chatsToolMemory => 'Memory';

  @override
  String get chatsToolFiles => 'Files';

  @override
  String get chatsToolTerminal => 'Terminal';

  @override
  String get chatsToolOtherBots => 'Message other bots';

  @override
  String get chatsShuffleFace => 'Shuffle';

  @override
  String get chatsColorYellow => 'Yellow';

  @override
  String get chatsColorBlue => 'Blue';

  @override
  String get chatsColorOrange => 'Orange';

  @override
  String get chatsColorPurple => 'Purple';

  @override
  String get chatsColorGreen => 'Green';

  @override
  String get chatsBackToChats => 'Back to chats';

  @override
  String get chatsAllThreads => 'All threads';

  @override
  String chatsTasksRunning(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks running',
      one: '1 task running',
    );
    return '$_temp0';
  }

  @override
  String get chatsBotChat => 'Bot Chat';

  @override
  String get chatsBotChatAbout =>
      'The always-on conversation. Pinned, never forks.';

  @override
  String get chatsSideChat => 'Side chat';

  @override
  String get chatsComposerChat => 'Chat';

  @override
  String get chatsComposerTask => 'Task';

  @override
  String get chatsComposerTaskHint => 'Describe the task';

  @override
  String get chatsComposerMakeTask => 'Make a task';

  @override
  String chatsThreadsTitle(String bot) {
    return '$bot\'s threads';
  }

  @override
  String chatsTaskThreads(int count) {
    return 'Task threads · $count';
  }

  @override
  String chatsSideChats(int count) {
    return 'Side chats · $count';
  }

  @override
  String get chatsNoTaskThreads =>
      'No tasks yet. Switch the composer to Task to make one.';

  @override
  String get chatsNoSideChats => 'No side chats.';

  @override
  String get chatsUntitledChat => 'Untitled chat';

  @override
  String get chatsLoadFailed => 'Couldn\'t load this.';

  @override
  String get chatsNewChat => 'New chat';

  @override
  String get chatsNewChatFailed => 'Couldn\'t open a new chat.';

  @override
  String get chatsNewTask => 'New task';

  @override
  String get chatsTaskRunning => 'Running now';

  @override
  String chatsTaskRunningStep(int step, int steps) {
    return 'Running now · step $step of $steps';
  }

  @override
  String get chatsTaskPaused => 'paused';

  @override
  String get chatsTaskLastOk => 'last run OK';

  @override
  String get chatsTaskLastFailed => 'last run failed';

  @override
  String get chatsTaskNotRun => 'not run yet';

  @override
  String get chatsProfileLoading => 'Loading the bot…';

  @override
  String get chatsEdit => 'Edit';

  @override
  String get chatsEditBotTitle => 'Edit bot';

  @override
  String get chatsSave => 'Save';

  @override
  String get chatsCancel => 'Cancel';

  @override
  String get chatsChangeFailed => 'Couldn\'t save that. Try again.';

  @override
  String get chatsRunningTask => 'Running a task';

  @override
  String get chatsRunningOn => 'Running a task on';

  @override
  String get chatsStatTasks => 'Tasks';

  @override
  String get chatsStatThreads => 'Threads';

  @override
  String get chatsStatMemories => 'Memories';

  @override
  String get chatsSectionTasks => 'Tasks';

  @override
  String get chatsSectionSetup => 'Setup';

  @override
  String get chatsSectionTools => 'Tools';

  @override
  String chatsTaskPausedSchedule(String schedule) {
    return '$schedule · paused';
  }

  @override
  String chatsTaskEnabled(String task) {
    return '$task enabled';
  }

  @override
  String get chatsSetupModel => 'Model';

  @override
  String chatsModelSameAsHermes(String model) {
    return 'Same as Hermes ($model)';
  }

  @override
  String get chatsSetupPersona => 'Persona';

  @override
  String get chatsSetupSkills => 'Skills and tools';

  @override
  String chatsSkillsSummary(int skills, int mcp) {
    return '$skills on · $mcp MCP';
  }

  @override
  String get chatsSetupMemory => 'Memory';

  @override
  String get chatsMemoryViewEdit => 'View and edit';

  @override
  String get chatsDuplicate => 'Duplicate';

  @override
  String chatsDuplicateTitle(String bot) {
    return 'Duplicate $bot';
  }

  @override
  String chatsCopyName(String bot) {
    return '$bot copy';
  }

  @override
  String chatsDuplicated(String bot) {
    return 'Made $bot';
  }

  @override
  String get chatsHide => 'Hide from chats';

  @override
  String get chatsHidden => 'Hidden from Chats';

  @override
  String get chatsDeleteBot => 'Delete bot';

  @override
  String chatsDeleteBotTitle(String bot) {
    return 'Delete $bot?';
  }

  @override
  String get chatsDeleteBotMessage =>
      'Its memory, skills, keys and tasks are deleted too. This can\'t be undone.';

  @override
  String chatsDeleted(String bot) {
    return 'Deleted $bot';
  }

  @override
  String get chatsMainBotNote => 'The main bot can\'t be hidden or deleted.';

  @override
  String get chatsPersonaHelp =>
      'Who the bot is and how it talks (its SOUL.md).';

  @override
  String get chatsPersonaSaved => 'Persona saved';

  @override
  String chatsMemoriesTitle(String bot) {
    return 'What $bot remembers';
  }

  @override
  String get chatsMemoriesAboutBot => 'Its notes';

  @override
  String get chatsMemoriesAboutYou => 'About you';

  @override
  String get chatsNoMemoriesTitle => 'Nothing remembered yet';

  @override
  String chatsNoMemoriesMessage(String bot) {
    return '$bot saves what it learns here as you talk.';
  }

  @override
  String get chatsEditMemoryTitle => 'Edit memory';

  @override
  String get chatsForget => 'Forget';

  @override
  String get chatsForgetTitle => 'Forget this?';

  @override
  String get chatsMore => 'More';

  @override
  String get chatsRoomName => 'Name';

  @override
  String get chatsRoomNameHint => 'Launch room';

  @override
  String chatsRoomPick(int count, int min, int max) {
    return 'Bots · $count picked ($min to $max)';
  }

  @override
  String get chatsNewRoomFailed => 'Couldn\'t make the room. Try again.';

  @override
  String get chatsRoomStart =>
      'Say something to start. @name talks to one bot.';

  @override
  String chatsRoomThinking(String bot) {
    return '$bot is thinking…';
  }

  @override
  String chatsRoomCouldNotAnswer(String bot) {
    return '$bot couldn\'t answer.';
  }

  @override
  String get chatsRoomComposerHint => 'Message the room';

  @override
  String get chatsRoomSendFailed => 'Couldn\'t send that. Try again.';

  @override
  String get chatsRoomReconnecting => 'Can\'t reach the room. Trying again…';

  @override
  String get chatsDeleteRoom => 'Delete room';

  @override
  String chatsDeleteRoomTitle(String room) {
    return 'Delete $room?';
  }

  @override
  String get chatsDeleteRoomMessage =>
      'Its messages are deleted and its bots stop.';

  @override
  String get chatsImageUnavailable => 'Image unavailable';

  @override
  String get chatsOpenImage => 'Open image';

  @override
  String get chatsCopyPath => 'Copy path';

  @override
  String get chatsPathCopied => 'Path copied';

  @override
  String get chatsCopyCode => 'Copy code';

  @override
  String get chatsCopyAsText => 'Copy as text';

  @override
  String get chatsSelectText => 'Select text';

  @override
  String get chatsDone => 'Done';

  @override
  String get chatsFileFailed => 'Couldn\'t open the file.';

  @override
  String get chatsFileOnMachine => 'On the machine';

  @override
  String get chatsFileImage => 'Image';

  @override
  String get chatsFileAudio => 'Audio';

  @override
  String get chatsFileVideo => 'Video';

  @override
  String get chatsFilePdf => 'PDF';

  @override
  String get chatsFileText => 'Text';

  @override
  String get chatsFileArchive => 'Archive';

  @override
  String get chatsFileOther => 'File';

  @override
  String get chatsModelSameAsHermesShort => 'Same as Hermes';

  @override
  String chatsModelSameAsBot(String bot) {
    return 'Same as $bot';
  }

  @override
  String chatsPickBotModel(String bot) {
    return 'Model for $bot';
  }

  @override
  String get chatsPickNewBotModel => 'Model for the new bot';

  @override
  String get chatsUnhide => 'Show in Chats';

  @override
  String get chatsUnhidden => 'Back in Chats';

  @override
  String chatsHiddenCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hidden bots',
      one: '1 hidden bot',
    );
    return '$_temp0';
  }

  @override
  String get chatsHiddenTitle => 'Hidden from Chats';

  @override
  String activityFromTask(String task) {
    return 'From $task';
  }

  @override
  String get activityInBotChat => 'In Bot Chat';

  @override
  String get activityInSideChat => 'In a side chat';

  @override
  String get activityOpenTask => 'Open task';

  @override
  String get activityOpenChat => 'Open chat';

  @override
  String get chatsAdvanced => 'Advanced';

  @override
  String get chatsPersonaHint =>
      'Who the bot is and how it talks (SOUL.md). Leave empty for Hermes\'s default.';

  @override
  String get controlServersSection => 'Local model servers';

  @override
  String get controlServersNote =>
      'Models you run yourself (oMLX, Ollama, LM Studio, llama.cpp, vLLM…). Every bot can use them.';

  @override
  String get controlServersAdd => 'Add local model server';

  @override
  String controlServerLine(String url, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count models',
      one: '1 model',
      zero: 'no models',
    );
    return '$url · $_temp0';
  }

  @override
  String get controlServerIsDefault => 'Default model runs here';

  @override
  String get controlServerFromDeploy => 'Set in deploy/.env (MODEL_BASE_URL)';

  @override
  String get controlServerUse => 'Use';

  @override
  String controlServerPickDefault(String name) {
    return 'Default model from $name';
  }

  @override
  String get controlServerNewTitle => 'Add local model server';

  @override
  String get controlServerEditTitle => 'Local model server';

  @override
  String get controlServerName => 'Name';

  @override
  String get controlServerNameHint => 'e.g. oMLX on my Mac';

  @override
  String get controlServerUrl => 'Base URL';

  @override
  String get controlServerUrlHelp =>
      'Up to /v1. On the computer that runs Hermes: http://host.docker.internal:8000/v1. On another one: its LAN or Tailscale address, e.g. http://192.168.1.20:11434/v1';

  @override
  String get controlServerUrlInvalid =>
      'Enter a full address starting with http:// or https://';

  @override
  String get controlServerLoopbackTitle =>
      'localhost won\'t reach your computer';

  @override
  String get controlServerLoopbackBody =>
      'Hermes runs in Docker, so localhost and 127.0.0.1 mean the Hermes container, not your computer. If the server runs on the same computer, use host.docker.internal (Docker Desktop on Mac and Windows; this stack sets it up on Linux too). Otherwise use the computer\'s LAN or Tailscale IP. Either way, the server must listen on 0.0.0.0, not 127.0.0.1.';

  @override
  String get controlServerUseHostDocker => 'Use host.docker.internal';

  @override
  String get controlServerKey => 'API key (optional)';

  @override
  String get controlServerKeyHint => 'Only if the server asks for one';

  @override
  String get controlServerKeySaved =>
      'A key is saved. Leave this empty to keep it.';

  @override
  String get controlServerKeyRemove => 'Remove the saved key';

  @override
  String get controlServerApiMode => 'API type';

  @override
  String get controlServerApiAuto => 'Detect (usually Chat Completions)';

  @override
  String get controlServerApiChat => 'Chat Completions';

  @override
  String get controlServerApiResponses => 'Responses API';

  @override
  String get controlServerApiAnthropic => 'Anthropic Messages';

  @override
  String get controlServerTest => 'Test connection';

  @override
  String get controlServerTesting => 'Testing from Hermes…';

  @override
  String controlServerTestOk(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Connected: $count models found',
      one: 'Connected: 1 model found',
    );
    return '$_temp0';
  }

  @override
  String controlServerTestUrlChanged(String url) {
    return 'It answered at $url; that address will be saved.';
  }

  @override
  String get controlServerTestFailed => 'Could not run the test';

  @override
  String controlServerHermesSaid(String message) {
    return 'Hermes said: $message';
  }

  @override
  String get controlServerProblemLoopback =>
      'Nothing answered at localhost. That is the Hermes container, not your computer: use host.docker.internal or the computer\'s IP.';

  @override
  String get controlServerProblemUnreachable =>
      'Nothing answered at that address. Check that the server is running, the address and port are right, and that it listens on 0.0.0.0 (not 127.0.0.1). A firewall can block it too.';

  @override
  String get controlServerProblemTimeout =>
      'The server did not answer in time. Check that the Hermes machine can reach it (same network or tailnet) and that no firewall is in the way.';

  @override
  String get controlServerProblemAuth =>
      'The server refused the API key. Check the key, or leave it empty if the server needs none.';

  @override
  String get controlServerProblemNotFound =>
      'The server answered, but has no model list there. The base URL usually ends in /v1, e.g. http://192.168.1.20:11434/v1';

  @override
  String get controlServerProblemHttp =>
      'The server answered with an error. Check the address, and the server\'s own log.';

  @override
  String get controlServerProblemNotOpenai =>
      'Something answered, but it is not an OpenAI-compatible API. Check the port and the path (usually /v1).';

  @override
  String get controlServerProblemNoModels =>
      'Connected, but no models are loaded. Load or download a model on the server, then test again.';

  @override
  String get controlServerProblemWrongApi =>
      'The server lists models but does not chat over this API type. Pick another API type below and test again.';

  @override
  String get controlServerModel => 'Default model';

  @override
  String get controlServerModelHint =>
      'Test the connection to pick one, or type its id';

  @override
  String get controlServerModels => 'Models it serves';

  @override
  String get controlServerMakeDefault =>
      'Make it the default model for all bots';

  @override
  String get controlServerSave => 'Save';

  @override
  String controlServerSaved(String name) {
    return '$name saved';
  }

  @override
  String get controlServerSaveFailed => 'Could not save the server';

  @override
  String get controlServerRemove => 'Remove';

  @override
  String controlServerRemoveTitle(String name) {
    return 'Remove $name?';
  }

  @override
  String get controlServerRemoveMessage =>
      'Bots can no longer use its models. Nothing changes on the server itself.';

  @override
  String controlServerRemoved(String name) {
    return '$name removed';
  }

  @override
  String get controlServerNotOnAllBots =>
      'Not on every bot yet. Save to add it to all of them.';

  @override
  String get controlServerGone => 'This server is no longer on the machine.';

  @override
  String get hermesSettingsRow => 'Your Hermes';

  @override
  String get hermesSettingsAllSet => 'All set';

  @override
  String hermesSettingsToFix(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count things to fix',
      one: '1 thing to fix',
    );
    return '$_temp0';
  }

  @override
  String get hermesSettingsSignIn => 'Sign in needed';

  @override
  String get hermesTitle => 'Your Hermes';

  @override
  String get hermesModeBundled =>
      'This machine runs its own Hermes, set up together with the companion. Its settings are in deploy/hermes on the machine.';

  @override
  String get hermesModeRemote =>
      'The companion uses a Hermes you already run. It changes Hermes\'s settings only when you confirm it here.';

  @override
  String get hermesAddressesSection => 'Addresses';

  @override
  String get hermesWebAccess => 'Web Access';

  @override
  String get hermesApiServer => 'API server';

  @override
  String get hermesVersion => 'Version';

  @override
  String hermesVersionValue(String version, String standing) {
    String _temp0 = intl.Intl.selectLogic(standing, {
      'tested': 'tested',
      'newer': 'newer than tested',
      'untested_older': 'older than tested',
      'older': 'too old',
      'other': 'not compared',
    });
    return '$version ($_temp0)';
  }

  @override
  String get hermesNotKnown => 'Not known yet';

  @override
  String get hermesSignInSection => 'Sign-in';

  @override
  String hermesSignedInAs(String user) {
    return 'Signed in as $user';
  }

  @override
  String get hermesSignedIn => 'Signed in';

  @override
  String get hermesSignedInFromEnv =>
      'Signed in with the session token set on the machine (HERMES_WEB_TOKEN).';

  @override
  String get hermesSignedOut =>
      'Not signed in. Until you sign in, only the main bot can chat, and bots, tasks and models can\'t be managed.';

  @override
  String get hermesSignOut => 'Sign out';

  @override
  String get hermesSignOutTitle => 'Sign out of Hermes?';

  @override
  String get hermesSignOutMessage =>
      'The companion forgets its sign-in. Other bots and management stop working until you sign in again.';

  @override
  String get hermesTokenLabel => 'Session token';

  @override
  String get hermesTokenHelp =>
      'HERMES_DASHBOARD_SESSION_TOKEN from your Hermes\'s .env file.';

  @override
  String get hermesUsername => 'Username';

  @override
  String get hermesPassword => 'Password';

  @override
  String get hermesPasswordHelp =>
      'Your Hermes\'s own sign-in. The password is used once and not kept; the companion keeps Hermes\'s sign-in, encrypted.';

  @override
  String get hermesProvider => 'Sign in with';

  @override
  String get hermesSignInButton => 'Sign in';

  @override
  String hermesBrowserButton(String provider) {
    return 'Sign in with $provider';
  }

  @override
  String get hermesBrowserHelp =>
      'Opens your Hermes\'s sign-in page in the browser. When it says you\'re done, come back here.';

  @override
  String get hermesBrowserWaiting => 'Waiting for the browser…';

  @override
  String get hermesBrowserDonePage => 'Signed in. You can go back to the app.';

  @override
  String get hermesBrowserFailed => 'The sign-in didn\'t finish. Try again.';

  @override
  String get hermesNoBrowserSignIn =>
      'Your Hermes offers no sign-in page. Set HERMES_AUTH to token or password on the machine.';

  @override
  String get hermesSignedInDone => 'Signed in to Hermes';

  @override
  String get hermesChecksSection => 'Requirements';

  @override
  String hermesCheckTitle(String id) {
    String _temp0 = intl.Intl.selectLogic(id, {
      'reachable': 'Hermes answers',
      'web_access': 'Web Access is on',
      'signed_in': 'Signed in',
      'api_server': 'API server is on',
      'version': 'Supported version',
      'approvals': 'Asks before risky commands',
      'other_bots': 'Every bot is served',
      'other': 'Requirement',
    });
    return '$_temp0';
  }

  @override
  String hermesCheckStatus(String status) {
    String _temp0 = intl.Intl.selectLogic(status, {
      'ok': 'OK',
      'missing': 'Missing',
      'warn': 'Check this',
      'other': 'Not checked',
    });
    return '$_temp0';
  }

  @override
  String hermesCheckFix(String id) {
    String _temp0 = intl.Intl.selectLogic(id, {
      'reachable': 'The companion can\'t reach Hermes at this address. Check that Hermes is running, that HERMES_WEB_URL is right, and that no firewall blocks the port.',
      'web_access': 'Turn on Web Access in Hermes\'s config.yaml (webapp: enabled: true, host: 0.0.0.0, port: 9120) with a sign-in, then restart Hermes.',
      'signed_in': 'Sign in above. The session token, or a username and password, come from whoever set up Hermes.',
      'api_server': 'Set API_SERVER_KEY and API_SERVER_HOST=0.0.0.0 in Hermes\'s .env and restart it, or turn it on below.',
      'version': 'Update Hermes. The companion needs Hermes 1.0.3 or later.',
      'approvals': 'Bots run risky commands without asking. Set approvals.mode to manual or smart in Hermes\'s config.yaml, or change it below.',
      'other_bots': 'Only the main bot is served to apps. Turn on gateway.multiplex_profiles in Hermes\'s config.yaml, or change it below.',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get hermesCheckVersionNewer =>
      'This Hermes is newer than the companion was tested with. What it reports works; anything it lacks is listed under What works.';

  @override
  String hermesCheckFound(String detail) {
    return 'Found: $detail';
  }

  @override
  String get hermesFixApprovals => 'Ask first';

  @override
  String get hermesFixApprovalsTitle => 'Ask before risky commands?';

  @override
  String get hermesFixApprovalsMessage =>
      'Sets approvals.mode to manual in your Hermes\'s config.yaml. Bots then wait for your answer before risky commands. This also applies to other apps that use this Hermes.';

  @override
  String get hermesFixMultiplex => 'Serve every bot';

  @override
  String get hermesFixMultiplexTitle => 'Serve every bot to apps?';

  @override
  String get hermesFixMultiplexMessage =>
      'Turns on gateway.multiplex_profiles in your Hermes\'s config.yaml and restarts its gateway. Chats running now stop.';

  @override
  String get hermesFixApiServer => 'Turn on';

  @override
  String get hermesFixApiServerTitle => 'Turn on the API server?';

  @override
  String get hermesFixApiServerMessage =>
      'Writes a new API_SERVER_KEY and API_SERVER_HOST=0.0.0.0 to your Hermes\'s .env and restarts its gateway. Other apps that use the old key need the new one.';

  @override
  String get hermesFixConfirm => 'Change it';

  @override
  String get hermesFixRestartConfirm => 'Change and restart';

  @override
  String get hermesFixDone => 'Changed';

  @override
  String get hermesFixRestarting => 'Changed. Hermes is restarting.';

  @override
  String get hermesFeaturesSection => 'What works';

  @override
  String hermesFeatureName(String id) {
    String _temp0 = intl.Intl.selectLogic(id, {
      'chat': 'Chat',
      'approvals': 'Approvals',
      'management': 'Bots and settings',
      'tasks': 'Tasks',
      'local_models': 'Local model servers',
      'files': 'Files from bots',
      'library': 'Library',
      'messaging': 'Messaging',
      'integrations': 'Integrations',
      'webhooks': 'Webhooks',
      'usage': 'Usage',
      'voice': 'Voice',
      'other': 'Feature',
    });
    return '$_temp0';
  }

  @override
  String get hermesFeatureOn => 'Available';

  @override
  String hermesFeatureOff(String reason) {
    return 'Not available: $reason';
  }

  @override
  String get hermesFeatureOffShort => 'Not available';

  @override
  String get hermesBotsSection => 'Bots';

  @override
  String get hermesBotReady => 'Ready';

  @override
  String get hermesBotNotReady => 'Not reachable yet';

  @override
  String get hermesPermissionsSection => 'Permissions';

  @override
  String get hermesShareEndpoints => 'Share local model servers with every bot';

  @override
  String get hermesShareEndpointsHelp =>
      'On: a model server you add in this app goes to every bot on your Hermes, with its key, and new bots get the servers of the bot they start from. Off: it goes to the main bot only.';

  @override
  String get hermesMcpRedirect => 'Sign in to MCP servers from this app';

  @override
  String get hermesMcpRedirectHelp =>
      'On: signing in to an MCP server from this app points that server\'s sign-in return address in your Hermes at the companion, so your phone can finish the sign-in. Off: your Hermes is left as it is; sign in to those servers from Hermes itself.';

  @override
  String hermesUnavailableHere(String reason) {
    return 'Not available on this Hermes: $reason';
  }

  @override
  String get chatStop => 'Stop';

  @override
  String get chatStopFailed => 'Couldn\'t stop the reply. Try again.';

  @override
  String get chatStopNotStarted =>
      'The reply is still starting. Try again in a moment.';

  @override
  String get chatReplyStopped => 'You stopped this reply.';

  @override
  String chatBusyTitle(String botName) {
    return '$botName is still replying';
  }

  @override
  String get chatBusyQueue => 'Queue';

  @override
  String get chatBusyQueueAbout => 'Sends it when this reply ends';

  @override
  String get chatBusyRedirect => 'Redirect now';

  @override
  String get chatBusyRedirectAbout =>
      'Adds it to the reply in progress, so the bot changes course';

  @override
  String get chatBusyRedirectUnavailable =>
      'The reply has not started yet, so it can only be queued';

  @override
  String get chatRedirectQueued =>
      'Couldn\'t redirect the reply now, so your message was queued.';

  @override
  String get chatRedirectFailed =>
      'Couldn\'t redirect the reply. It stays queued.';

  @override
  String chatQueueTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count queued messages',
      one: '1 queued message',
    );
    return '$_temp0';
  }

  @override
  String get chatQueuePaused => 'Paused because you stopped the reply';

  @override
  String get chatQueueResume => 'Send now';

  @override
  String get chatQueueEdit => 'Edit';

  @override
  String get chatQueueRemove => 'Remove';

  @override
  String get chatQueueRedirect => 'Redirect now';

  @override
  String get chatQueueEditTitle => 'Edit queued message';

  @override
  String get chatQueueActions => 'Queued message actions';

  @override
  String get chatsChatActions => 'Chat actions';

  @override
  String get chatsRename => 'Rename';

  @override
  String get chatsRenameTitle => 'Rename chat';

  @override
  String get chatsRenameHint => 'Chat name';

  @override
  String get chatsPin => 'Pin';

  @override
  String get chatsUnpin => 'Unpin';

  @override
  String get chatsPinned => 'Pinned';

  @override
  String get chatsArchive => 'Archive';

  @override
  String get chatsArchivedNote => 'Chat archived';

  @override
  String get chatsUndo => 'Undo';

  @override
  String get chatsRestore => 'Restore';

  @override
  String get chatsRestoredNote => 'Chat restored';

  @override
  String get chatsDelete => 'Delete';

  @override
  String get chatsDeleteTitle => 'Delete this chat?';

  @override
  String chatsDeleteMessage(String title, String botName) {
    return '“$title” and its messages are deleted for good, on $botName too.';
  }

  @override
  String chatsDeleteBusy(String botName) {
    return '$botName is replying in this chat. Stop the reply or let it finish, then delete it.';
  }

  @override
  String get chatsArchivedAction => 'Archived chats';

  @override
  String get chatsArchivedTitle => 'Archived chats';

  @override
  String get chatsNoArchivedTitle => 'No archived chats';

  @override
  String get chatsNoArchivedMessage =>
      'Chats you archive wait here, ready to restore.';

  @override
  String get chatsArchivedLocalOnly =>
      'Showing chats archived on this phone. Chats archived elsewhere show up once Hermes management is set up.';

  @override
  String get chatsSideChatSearch => 'Search chats';

  @override
  String get chatsSideChatSearchHint => 'Search side chats';

  @override
  String get chatsSideChatSearchNote =>
      'Searches chat names and the messages synced on this phone.';

  @override
  String chatsSideChatSearchEmpty(String query) {
    return 'No chats match “$query”';
  }

  @override
  String get chatsSideChatSearchNameMatch => 'Name matches';

  @override
  String get chatsSideChatSearchArchived => 'Archived';

  @override
  String get tasksStop => 'Stop';

  @override
  String get tasksStopped => 'Run stopped';

  @override
  String get tasksNothingToStop => 'Nothing was running';

  @override
  String get chatAttach => 'Attach';

  @override
  String get chatAttachPhotos => 'Photo library';

  @override
  String get chatAttachCamera => 'Take a photo';

  @override
  String get chatAttachFile => 'File';

  @override
  String get chatAttachFileAbout =>
      'Goes to the bot\'s machine, where the bot can open it';

  @override
  String chatAttachRemove(String name) {
    return 'Remove $name';
  }

  @override
  String chatAttachTooMany(int count) {
    return 'A message can carry $count attachments at most.';
  }

  @override
  String chatAttachTooLarge(String name, String limit) {
    return '$name is too big to send (the limit is $limit).';
  }

  @override
  String get chatAttachImagesTooLarge =>
      'These photos are too big to send together. Send the rest in another message.';

  @override
  String chatAttachUnreadable(String name) {
    return 'Couldn\'t read $name.';
  }

  @override
  String get chatAttachPickFailed =>
      'Couldn\'t open the picker. Check botbotbot\'s permissions in system settings.';

  @override
  String get chatAttachmentMissing =>
      'This attachment is no longer on this phone.';

  @override
  String chatFileSizeBytes(String size) {
    return '$size B';
  }

  @override
  String chatFileSizeKb(String size) {
    return '$size KB';
  }

  @override
  String chatFileSizeMb(String size) {
    return '$size MB';
  }

  @override
  String chatQueuedAttachments(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count attachments',
      one: '1 attachment',
    );
    return '$_temp0';
  }

  @override
  String get chatBusyRedirectNoAttachments =>
      'A message with attachments can only be queued';

  @override
  String get chatVoice => 'Voice input';

  @override
  String chatVoiceRecording(String time) {
    return 'Recording $time';
  }

  @override
  String get chatVoiceDone => 'Turn into text';

  @override
  String get chatVoiceCancel => 'Cancel recording';

  @override
  String get chatVoiceTranscribing => 'Turning speech into text…';

  @override
  String get chatVoiceNoPermission =>
      'Allow the microphone for botbotbot in system settings to talk to your bot.';

  @override
  String get chatVoiceStartFailed => 'Couldn\'t start recording.';

  @override
  String get chatVoiceNothingHeard =>
      'Didn\'t catch anything. Try again a little closer to the phone.';

  @override
  String get chatVoiceFailed => 'Couldn\'t turn the recording into text.';

  @override
  String chatVoiceLimit(int minutes) {
    return 'Recording stopped at $minutes minutes.';
  }

  @override
  String get chatVoiceOffTitle => 'Speech to text is off';

  @override
  String chatVoiceOffMessage(String bot) {
    return '$bot\'s machine has speech to text turned off (stt.enabled in its config). Turn it on in Config to talk instead of typing.';
  }

  @override
  String get chatVoiceNotSetUpTitle => 'Speech to text is not set up';

  @override
  String chatVoiceNotSetUpMessage(String bot) {
    return '$bot\'s machine has no speech-to-text provider it can use. Add a key for one (such as OpenAI, Groq or Mistral) in API keys, or install local Whisper on the machine.';
  }

  @override
  String get chatVoiceOpenKeys => 'API keys';

  @override
  String get chatVoiceOpenConfig => 'Config';

  @override
  String get chatVoiceNotNow => 'Not now';

  @override
  String get chatReadAloud => 'Read aloud';

  @override
  String get chatReadAloudStop => 'Stop reading';

  @override
  String get chatReadAloudLoading => 'Getting the audio…';

  @override
  String get chatReadAloudOffTitle => 'Read aloud is not set up';

  @override
  String chatReadAloudOffMessage(String bot) {
    return '$bot\'s machine has no text-to-speech provider it can use. Add a key for one (such as OpenAI or ElevenLabs) in API keys, or set tts.provider in its config (Edge needs no key).';
  }

  @override
  String get chatReadAloudFailed => 'Couldn\'t read this aloud.';

  @override
  String get chatToolInput => 'Input';

  @override
  String get chatToolOutput => 'Output';

  @override
  String chatToolShowAll(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Show $count more lines',
      one: 'Show 1 more line',
    );
    return '$_temp0';
  }

  @override
  String get chatToolShowDetails => 'Show input and output';

  @override
  String get otherChatsTitle => 'Other conversations';

  @override
  String get otherChatsAction => 'Other conversations';

  @override
  String otherChatsAbout(String bot) {
    return 'What $bot talked about outside the app: on messaging apps, the command line and in scheduled runs. Read them here; to follow one up, continue it in a side chat.';
  }

  @override
  String get otherChatsEmptyTitle => 'No other conversations';

  @override
  String otherChatsEmptyMessage(String bot) {
    return 'When $bot talks on Telegram, Slack, the command line or in scheduled runs, those conversations show up here.';
  }

  @override
  String get otherChatsMore => 'Show more';

  @override
  String otherChatSource(String source) {
    String _temp0 = intl.Intl.selectLogic(source, {
      'acp': 'Editor',
      'bluebubbles': 'iMessage',
      'cli': 'Command line',
      'codex': 'Codex',
      'cron': 'Scheduled task',
      'desktop': 'Hermes desktop',
      'dingtalk': 'DingTalk',
      'discord': 'Discord',
      'email': 'Email',
      'feishu': 'Feishu',
      'google_chat': 'Google Chat',
      'googlechat': 'Google Chat',
      'homeassistant': 'Home Assistant',
      'irc': 'IRC',
      'kanban': 'Kanban',
      'line': 'LINE',
      'local': 'This machine',
      'matrix': 'Matrix',
      'mattermost': 'Mattermost',
      'ntfy': 'ntfy',
      'oneshot': 'One-off run',
      'qqbot': 'QQ',
      'signal': 'Signal',
      'simplex': 'SimpleX Chat',
      'slack': 'Slack',
      'sms': 'SMS',
      'teams': 'Microsoft Teams',
      'telegram': 'Telegram',
      'tui': 'Terminal',
      'webhook': 'Webhook',
      'wecom': 'WeCom',
      'weixin': 'WeChat',
      'whatsapp': 'WhatsApp',
      'whatsapp_cloud': 'WhatsApp',
      'other': 'Elsewhere',
    });
    return '$_temp0';
  }

  @override
  String otherChatMessages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count messages',
      one: '1 message',
    );
    return '$_temp0';
  }

  @override
  String otherChatReadOnly(String source) {
    return 'This conversation happened on $source. A reply from the app would not reach it there, so it is read-only here.';
  }

  @override
  String get otherChatContinue => 'Continue in a side chat';

  @override
  String otherChatContinueDraft(String source, String title) {
    return 'About our $source conversation “$title”: ';
  }

  @override
  String get otherChatEmpty => 'No messages to show';

  @override
  String otherChatLastRows(int count) {
    return 'Showing the last $count messages.';
  }

  @override
  String get chatModelPill => 'Model for this chat';

  @override
  String get chatModelPickTitle => 'Model for this chat';

  @override
  String chatModelSameAsBot(String model) {
    return 'Same as the bot ($model)';
  }

  @override
  String get chatModelSameAsBotNoModel => 'Same as the bot';

  @override
  String get chatModelOwnNote =>
      'This chat has its own model, and Hermes can\'t release it. “Same as the bot” sets the chat to the bot\'s model as it is now; later changes to the bot\'s model won\'t reach this chat.';

  @override
  String chatReasoningPill(String level) {
    return 'Reasoning: $level';
  }

  @override
  String get chatReasoningPillTooltip => 'Reasoning effort for this chat';

  @override
  String chatReasoningLevel(String level) {
    String _temp0 = intl.Intl.selectLogic(level, {
      'none': 'Off',
      'minimal': 'Minimal',
      'low': 'Low',
      'medium': 'Medium',
      'high': 'High',
      'xhigh': 'Extra high',
      'max': 'Max',
      'ultra': 'Ultra',
      'other': '$level',
    });
    return '$_temp0';
  }

  @override
  String get chatReasoningDefault => 'Bot\'s default';

  @override
  String get chatReasoningTitle => 'Reasoning effort';

  @override
  String get chatReasoningAbout =>
      'How long the model thinks before it answers. More is slower and costs more. Applies from the next message.';

  @override
  String get chatReasoningSameAsBot => 'Same as the bot';

  @override
  String get chatSettingsSaved => 'Applies from the next message';

  @override
  String get slashNew => 'Start a new side chat';

  @override
  String get slashModel => 'Change this chat\'s model';

  @override
  String get slashReasoning =>
      'Set how long the model thinks (off, low, medium, high…)';

  @override
  String get slashStop => 'Stop the reply';

  @override
  String get slashQueue => 'Send a message after the reply';

  @override
  String get slashSteer => 'Redirect the reply with a message';

  @override
  String get slashTitle => 'Rename this chat';

  @override
  String get slashSkills => 'See and turn on the bot\'s skills';

  @override
  String get slashArgLevel => 'level';

  @override
  String get slashArgMessage => 'message';

  @override
  String get slashArgName => 'name';

  @override
  String get controlAccentLabel => 'Accent';

  @override
  String controlAccent(String name) {
    String _temp0 = intl.Intl.selectLogic(name, {
      'gold': 'Gold',
      'blue': 'Blue',
      'green': 'Green',
      'purple': 'Purple',
      'coral': 'Coral',
      'teal': 'Teal',
      'other': 'Accent',
    });
    return '$_temp0';
  }

  @override
  String get controlBlackTitle => 'Pure black';

  @override
  String get controlBlackSubtitle =>
      'Dark mode on a true black screen; easier on OLED batteries.';

  @override
  String get appearanceSection => 'Appearance';

  @override
  String get appearancePicture => 'Picture';

  @override
  String get appearanceBackground => 'Background';

  @override
  String get appearanceMenu => 'More';

  @override
  String get appearanceGenerated => 'Generated';

  @override
  String get appearancePhoto => 'Photo';

  @override
  String get appearanceNone => 'None';

  @override
  String appearancePictureTitle(String bot) {
    return '$bot\'s picture';
  }

  @override
  String appearancePictureChoice(int number) {
    return 'Picture $number';
  }

  @override
  String get appearanceChoosePhoto => 'Choose photo';

  @override
  String get appearanceRemovePhoto => 'Remove photo';

  @override
  String get appearanceNotAnImage =>
      'That file is not a photo the app can use.';

  @override
  String get appearanceCropTitle => 'Frame the picture';

  @override
  String get appearanceCropUse => 'Use photo';

  @override
  String get appearanceCropHint => 'Drag and pinch to frame it.';

  @override
  String appearanceBackgroundTitle(String bot) {
    return '$bot\'s background';
  }

  @override
  String get appearanceChatBackgroundTitle => 'This chat\'s background';

  @override
  String get appearanceSameAsBotChat => 'Same as Bot Chat';

  @override
  String appearanceBackdrop(String name) {
    String _temp0 = intl.Intl.selectLogic(name, {
      'dusk': 'Dusk',
      'ocean': 'Ocean',
      'meadow': 'Meadow',
      'ember': 'Ember',
      'dots': 'Dots',
      'grid': 'Grid',
      'waves': 'Waves',
      'diagonal': 'Lines',
      'other': 'Pattern',
    });
    return '$_temp0';
  }

  @override
  String get appearanceDim => 'Dim';

  @override
  String get appearanceBlur => 'Blur';

  @override
  String get appearancePreviewUser => 'What\'s new today?';

  @override
  String get appearancePreviewBot =>
      'Three things changed overnight. Here they are.';

  @override
  String get messagingSection => 'Messaging';

  @override
  String get messagingLoadFailed => 'Could not load this bot’s platforms.';

  @override
  String get messagingRetry => 'Retry';

  @override
  String get messagingLoading => 'Loading…';

  @override
  String get messagingNoneYet =>
      'Let people message this bot on Telegram, WhatsApp, Discord and more.';

  @override
  String get messagingAdd => 'Add a platform';

  @override
  String get messagingWhoCanMessage => 'Who can message';

  @override
  String messagingAskingCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count asking',
      one: '1 asking',
    );
    return '$_temp0';
  }

  @override
  String get messagingRestartNeeded =>
      'Some changes apply when the gateway restarts.';

  @override
  String get messagingRestartButton => 'Restart to apply';

  @override
  String get messagingStatusConnected => 'Connected';

  @override
  String get messagingStatusConnecting => 'Connecting';

  @override
  String get messagingStatusRestart => 'Restart to apply';

  @override
  String get messagingStatusSetup => 'Needs setup';

  @override
  String get messagingStatusOff => 'Off';

  @override
  String get messagingStatusStopped => 'Gateway stopped';

  @override
  String get messagingStatusError => 'Error';

  @override
  String get messagingHelpTelegram =>
      'Talk to the bot in Telegram. Let Telegram make a new bot for you, or paste a token from @BotFather.';

  @override
  String get messagingHelpDiscord =>
      'Talk to the bot in Discord. Make an application at discord.com/developers, add a bot to it, and paste its token.';

  @override
  String get messagingHelpSlack =>
      'Talk to the bot in your Slack workspace. Make a Slack app with Socket Mode, then paste its bot and app tokens.';

  @override
  String get messagingHelpWhatsapp =>
      'Talk to the bot in WhatsApp. Link a WhatsApp number by scanning a QR code, like WhatsApp on a computer.';

  @override
  String get messagingHelpWhatsappCloud =>
      'WhatsApp through Meta’s Business Cloud API, for a business number. Needs a Meta developer app.';

  @override
  String get messagingHelpSignal =>
      'Talk to the bot in Signal. Needs a signal-cli bridge running with the bot’s own number.';

  @override
  String get messagingHelpMatrix =>
      'Talk to the bot on Matrix. Make an account for the bot on your homeserver and paste its access token.';

  @override
  String get messagingHelpMattermost =>
      'Talk to the bot on your Mattermost server. Make a bot account there and paste its token.';

  @override
  String get messagingHelpEmail =>
      'Email the bot. Give it a mailbox of its own: its address, an app password, and the mail servers.';

  @override
  String get messagingHelpSms =>
      'Text the bot. Needs a Twilio account and phone number.';

  @override
  String get messagingHelpBluebubbles =>
      'iMessage through a BlueBubbles server running on a Mac.';

  @override
  String get messagingAddTitle => 'Add a platform';

  @override
  String get messagingAddIntro =>
      'Where should people be able to message this bot? Each bot has its own connections.';

  @override
  String get messagingCatalog => 'More from Hermes';

  @override
  String get messagingCatalogIntro =>
      'These are installed on your machine first; it takes a minute.';

  @override
  String get messagingInstall => 'Install';

  @override
  String get messagingInstallFailed => 'Hermes could not install it.';

  @override
  String messagingInstalledRestart(String name) {
    return '$name is installed. Restart the gateway to set it up.';
  }

  @override
  String get messagingPlatformGone =>
      'This platform is not available any more.';

  @override
  String get messagingTest => 'Test';

  @override
  String get messagingOn => 'On';

  @override
  String get messagingTelegramGuided => 'Make a new Telegram bot for me';

  @override
  String get messagingWhatsappLink => 'Link WhatsApp with a QR code';

  @override
  String get messagingWhatsappRelink => 'Link a different number';

  @override
  String get messagingSettings => 'Settings';

  @override
  String get messagingMoreSettings => 'More settings';

  @override
  String get messagingSave => 'Save';

  @override
  String get messagingDocs => 'How to set it up';

  @override
  String get messagingRemove => 'Remove';

  @override
  String messagingRemoveTitle(String name) {
    return 'Remove $name?';
  }

  @override
  String get messagingRemoveMessage =>
      'The bot stops answering there, and its saved tokens and settings for it are deleted from the machine.';

  @override
  String messagingRemoved(String name) {
    return '$name removed';
  }

  @override
  String get messagingSaved => 'Saved';

  @override
  String get messagingSavedRestart => 'Saved. Restart the gateway to apply it.';

  @override
  String get messagingSavedNeedsSetup =>
      'Saved. It still needs its required settings.';

  @override
  String get messagingSecretSaved => 'Saved — type to replace it';

  @override
  String get messagingValueSaved => 'Saved — type to change it';

  @override
  String get messagingShow => 'Show';

  @override
  String get messagingHide => 'Hide';

  @override
  String messagingRequiredLabel(String label) {
    return '$label (required)';
  }

  @override
  String get messagingWhereToGet => 'Where do I get this?';

  @override
  String get messagingAllowlistHelp =>
      'Only these people can message the bot here. Leave it empty and strangers are asked to pair instead; you approve them in Needs you.';

  @override
  String get messagingAllowlistEmpty => 'No one listed.';

  @override
  String get messagingAllowlistAdd => 'Add';

  @override
  String get messagingAllowlistAddHint => 'User or chat ID';

  @override
  String messagingAllowlistRemove(String entry) {
    return 'Remove $entry';
  }

  @override
  String get messagingTelegramTitle => 'New Telegram bot';

  @override
  String get messagingTelegramIntro =>
      'Telegram makes the bot for you: no token to copy. You confirm in Telegram, then choose who may message it.';

  @override
  String get messagingTelegramBotName => 'Name in Telegram';

  @override
  String get messagingTelegramStart => 'Start';

  @override
  String get messagingTelegramOpenHelp =>
      'Open Telegram and confirm the new bot there.';

  @override
  String get messagingTelegramOpen => 'Open Telegram';

  @override
  String get messagingTelegramScanHelp =>
      'Telegram on another device? Scan this code with it.';

  @override
  String get messagingTelegramWaiting => 'Waiting for Telegram…';

  @override
  String messagingTelegramReady(String username) {
    return 'Telegram made @$username.';
  }

  @override
  String get messagingTelegramAllowedHelp =>
      'Telegram user IDs that may message the bot. Yours is filled in; add more any time.';

  @override
  String messagingTelegramDone(String username) {
    return 'Telegram is connected (@$username).';
  }

  @override
  String get messagingSetupExpired => 'This setup expired';

  @override
  String get messagingSetupExpiredMessage =>
      'Start again; it only takes a minute.';

  @override
  String get messagingStartAgain => 'Start again';

  @override
  String get messagingWhatsappTitle => 'Link WhatsApp';

  @override
  String get messagingWhatsappIntro =>
      'Hermes links to WhatsApp the way WhatsApp on a computer does: you scan a code with the phone whose number the bot will use.';

  @override
  String get messagingWhatsappModeBot => 'Its own number';

  @override
  String get messagingWhatsappModeSelf => 'My number';

  @override
  String get messagingWhatsappModeBotHelp =>
      'Best: a spare phone or second number just for the bot. Anyone can message it; strangers ask to pair first.';

  @override
  String get messagingWhatsappModeSelfHelp =>
      'You talk to the bot in your own “Message yourself” chat. Other people’s chats are left alone.';

  @override
  String get messagingWhatsappShowQr => 'Show QR code';

  @override
  String get messagingWhatsappStarting => 'Starting WhatsApp on your machine…';

  @override
  String get messagingWhatsappScanHelp =>
      'On the phone with the bot’s number, open WhatsApp, go to Settings, Linked devices, Link a device, and scan this code.';

  @override
  String get messagingWhatsappSecondScreen =>
      'WhatsApp scans with the camera, so the phone that scans cannot be the one showing this code.';

  @override
  String messagingWhatsappLinked(String account) {
    return 'Linked: $account';
  }

  @override
  String get messagingWhatsappSaveHelp =>
      'Save to turn WhatsApp on for this bot.';

  @override
  String get messagingWhatsappDone => 'WhatsApp is connected.';

  @override
  String get messagingWhatsappFailed => 'WhatsApp could not link';

  @override
  String messagingPairingAsks(String who, String platform) {
    return '$who wants to message on $platform';
  }

  @override
  String messagingPairingAsksBot(String who, String bot, String platform) {
    return '$who wants to message $bot on $platform';
  }

  @override
  String messagingPairingDetail(String id) {
    return 'ID $id. They got a pairing code when they messaged the bot.';
  }

  @override
  String get messagingPairingApprove => 'Approve';

  @override
  String get messagingPairingDeny => 'Deny';

  @override
  String messagingPairingApproved(String who) {
    return '$who can message the bot now';
  }

  @override
  String messagingPairingDenied(String who) {
    return '$who was not let in';
  }

  @override
  String get messagingPairingExpired =>
      'That request expired. They can message the bot again for a new one.';

  @override
  String get messagingAccessIntro =>
      'When someone the bot doesn’t know messages it, they get a pairing code and wait here. Approve to let them talk to the bot. Allowlists are in each platform’s settings.';

  @override
  String messagingAccessWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Waiting ($count)',
      zero: 'Waiting',
    );
    return '$_temp0';
  }

  @override
  String get messagingAccessNoneWaiting => 'No one is waiting.';

  @override
  String messagingAccessPaired(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Paired ($count)',
      zero: 'Paired',
    );
    return '$_temp0';
  }

  @override
  String get messagingAccessNonePaired => 'No one is paired yet.';

  @override
  String get messagingRevoke => 'Revoke';

  @override
  String messagingRevokeTitle(String who) {
    return 'Revoke $who?';
  }

  @override
  String get messagingRevokeMessage =>
      'They can no longer message the bot, unless an allowlist still names them.';

  @override
  String messagingRevoked(String who) {
    return '$who can no longer message the bot';
  }

  @override
  String get messagingNotificationPairingTitle =>
      'Someone wants to talk to your bot';

  @override
  String get messagingNotificationPairingBody => 'Tap to approve or deny.';

  @override
  String get integTitle => 'Integrations';

  @override
  String get integIntro =>
      'Connect your bots to services and choose who provides their tools, memory and backup models.';

  @override
  String get integBotValue => 'Tools, memory, MCP';

  @override
  String get integSectionConnect => 'Connect';

  @override
  String get integSectionProviders => 'Providers';

  @override
  String get integMcpServers => 'MCP servers';

  @override
  String get integPlugins => 'Plugins';

  @override
  String get integSkills => 'Skills';

  @override
  String integOnCount(int count) {
    return '$count on';
  }

  @override
  String get integTools => 'Tools';

  @override
  String get integToolsValue => 'Voice, web, images…';

  @override
  String get integMemoryProviders => 'Memory providers';

  @override
  String get integMemoryProvidersValue => 'Built-in or a plugin';

  @override
  String get integRouting => 'Fallbacks and routing';

  @override
  String get integRoutingValue => 'Backup models, OpenRouter';

  @override
  String get integToolsIntro =>
      'Switch tools on or off for chats from the app. Open one to choose who provides it.';

  @override
  String get integToolsEmpty => 'No tools for this bot';

  @override
  String get integToolNeedsSetup => 'Needs setup';

  @override
  String integToolSetupStarted(String name) {
    return 'Setting up $name on the machine…';
  }

  @override
  String get integToolNeedsSubscription => 'Needs a Nous Portal subscription';

  @override
  String get integApplyAllBots => 'Apply to every bot';

  @override
  String get integApplyAllBotsHint => 'Provider, keys and model';

  @override
  String get integWebUse => 'Use the provider for';

  @override
  String get integWebBoth => 'Search and pages';

  @override
  String get integWebSearch => 'Search';

  @override
  String get integWebExtract => 'Reading pages';

  @override
  String integWebBackends(String search, String extract) {
    return 'Search: $search · Reading pages: $extract';
  }

  @override
  String get integAuto => 'automatic';

  @override
  String get integProvider => 'Provider';

  @override
  String get integProviderReady => 'Ready';

  @override
  String get integProviderNeedsKeys => 'Needs a key';

  @override
  String get integProviderNeedsAuth => 'Needs sign-in';

  @override
  String get integProviderNeedsSetup => 'Needs installing';

  @override
  String integKeys(String name) {
    return '$name keys';
  }

  @override
  String get integGetKey => 'Get a key';

  @override
  String get integKeysSaved => 'Keys saved';

  @override
  String get integOpenModels => 'Open Models';

  @override
  String get integInstall => 'Install';

  @override
  String get integInstalling => 'Installing…';

  @override
  String integInstallNeeded(String name) {
    return '$name needs installing on the machine before it works.';
  }

  @override
  String integInstallAgain(String name) {
    return 'Run $name\'s install again if it stopped working.';
  }

  @override
  String get integInstallDone => 'Installed.';

  @override
  String get integInstallFailed => 'The install did not finish.';

  @override
  String get integModel => 'Model';

  @override
  String get integMemoryIntro =>
      'Hermes always keeps its built-in memory. A provider adds long-term memory on top, one at a time. Changing it restarts the gateway.';

  @override
  String get integMemoryBuiltIn => 'Built-in only';

  @override
  String get integMemoryBuiltInHint => 'Memory files on the machine';

  @override
  String get integMemoryReady => 'Ready';

  @override
  String get integMemoryNeedsConfig => 'Needs settings';

  @override
  String get integMemoryUnavailable => 'Not available';

  @override
  String get integMemoryNeedsInstall => 'Needs installing';

  @override
  String get integMemoryMissing => 'Not installed';

  @override
  String get integInUse => 'In use';

  @override
  String get integMemoryMore => 'Get more memory providers';

  @override
  String get integMemoryDependencies => 'What it needs';

  @override
  String get integMemoryDependenciesOk => 'Everything it needs is installed.';

  @override
  String get integMemoryDependenciesMissing =>
      'Some of what it needs is not installed yet.';

  @override
  String get integMemoryInstall => 'Install what it needs';

  @override
  String get integMemoryReinstall => 'Install again';

  @override
  String get integMemorySettings => 'Settings';

  @override
  String get integMemorySaveUse => 'Save and use';

  @override
  String get integMemorySaveHint =>
      'Saving makes this the bot\'s memory provider. Secrets left blank stay as they are.';

  @override
  String integMemorySaved(String name) {
    return '$name saved and in use';
  }

  @override
  String integRange(String min, String max) {
    return 'From $min to $max.';
  }

  @override
  String get integPluginCatalog => 'Plugin catalog';

  @override
  String get integPluginBrowse => 'Browse plugins';

  @override
  String get integPluginSearch => 'Search plugins';

  @override
  String get integPluginNone => 'No plugins found';

  @override
  String integPluginShowing(int shown, int total) {
    return 'Showing $shown of $total. Search to narrow it down.';
  }

  @override
  String get integCatAll => 'All';

  @override
  String get integCatMemory => 'Memory';

  @override
  String get integCatTools => 'Tools';

  @override
  String get integCatVoice => 'Voice';

  @override
  String get integCatWeb => 'Web';

  @override
  String get integCatModels => 'Models';

  @override
  String get integCatPlatform => 'Platforms';

  @override
  String get integCatAutomation => 'Automation';

  @override
  String get integCatDesktop => 'Desktop';

  @override
  String get integCatGeneral => 'General';

  @override
  String get integTierOfficial => 'Official';

  @override
  String get integTierVerified => 'Verified';

  @override
  String get integTierCommunity => 'Community';

  @override
  String get integPluginNeedsKey => 'needs a key';

  @override
  String get integInstalled => 'Installed';

  @override
  String get integUpdateAvailable => 'Update';

  @override
  String integPluginInstalling(String name) {
    return 'Installing $name on the machine…';
  }

  @override
  String integPluginInstalled(String name) {
    return '$name installed';
  }

  @override
  String get integPluginInstalledRestart =>
      'It is on for every bot once the gateway restarts.';

  @override
  String get integPluginInstalledReady => 'It is on for every bot.';

  @override
  String get integPluginNeedsKeys => 'It needs these keys:';

  @override
  String get integOpenKeys => 'Add keys';

  @override
  String get integPluginUpdate => 'Update';

  @override
  String integPluginUpdated(String name) {
    return '$name updated';
  }

  @override
  String integPluginCurrent(String name) {
    return '$name is up to date';
  }

  @override
  String get integPluginNeedsReview =>
      'This update asks for more access. Review it in the Hermes dashboard.';

  @override
  String integPluginRemoveTitle(String name) {
    return 'Remove $name?';
  }

  @override
  String get integPluginRemoveMessage =>
      'It is deleted from the machine for every bot.';

  @override
  String get integPluginBuiltIn => 'Comes with Hermes: switch it off instead.';

  @override
  String get integPluginsUpdateAll => 'Update all';

  @override
  String get integPluginsUpdating => 'Updating…';

  @override
  String integPluginsUpdated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count plugins updated.',
      one: '1 plugin updated.',
      zero: 'No plugins updated.',
    );
    return '$_temp0';
  }

  @override
  String integPluginsNotUpdated(String names) {
    return 'Not updated: $names.';
  }

  @override
  String get integMcpAdd => 'Add MCP server';

  @override
  String get integMcpSuggestions => 'Suggestions';

  @override
  String get integMcpServer => 'Server';

  @override
  String get integMcpName => 'Name';

  @override
  String get integMcpNameHint => 'letters, digits, - and _';

  @override
  String get integMcpRemote => 'Remote (URL)';

  @override
  String get integMcpLocal => 'Local command';

  @override
  String get integMcpUrl => 'Address';

  @override
  String get integMcpAuth => 'Sign-in';

  @override
  String get integMcpAuthNoneShort => 'None';

  @override
  String get integMcpAuthTokenShort => 'Token';

  @override
  String get integMcpAuthOauthShort => 'OAuth';

  @override
  String get integMcpAuthNone => 'No sign-in';

  @override
  String get integMcpAuthToken => 'Uses a token';

  @override
  String get integMcpAuthOauth => 'Sign in with your account';

  @override
  String get integMcpToken => 'Token';

  @override
  String get integMcpTokenHint =>
      'Kept on the machine; the app never shows it again.';

  @override
  String get integMcpOauthHint =>
      'After adding, you sign in on this phone. The machine needs its public address set (PUBLIC_URL) for the sign-in to come back.';

  @override
  String get integMcpCommand => 'Command';

  @override
  String get integMcpArgs => 'Arguments';

  @override
  String get integMcpArgsHint => 'One per line';

  @override
  String get integMcpEnv => 'Environment variables';

  @override
  String get integMcpEnvKey => 'NAME';

  @override
  String get integMcpEnvValue => 'value';

  @override
  String get integMcpEnvAdd => 'Add variable';

  @override
  String get integMcpFor => 'Add to';

  @override
  String get integMcpAddButton => 'Add server';

  @override
  String get integMcpRestartHint =>
      'The bots get the server once the gateway restarts.';

  @override
  String integMcpAdded(String name) {
    return '$name added';
  }

  @override
  String integMcpFromPlugin(String plugin) {
    return 'From the $plugin plugin';
  }

  @override
  String get integMcpToolsAll => 'Every tool';

  @override
  String integMcpToolsOnly(String tools) {
    return 'Only: $tools';
  }

  @override
  String integMcpToolsExcept(String tools) {
    return 'Every tool but: $tools';
  }

  @override
  String get integMcpChooseTools => 'Choose tools';

  @override
  String integMcpToolsTitle(String name) {
    return 'Tools of $name';
  }

  @override
  String get integMcpPluginSignInHint =>
      'A plugin\'s server signs in through the Hermes dashboard on the machine.';

  @override
  String integMcpRemoveTitle(String name) {
    return 'Remove $name?';
  }

  @override
  String get integMcpRemoveAll => 'It is removed from every bot.';

  @override
  String get integMcpRemoveOne => 'It is removed from this bot.';

  @override
  String get integRemove => 'Remove';

  @override
  String get integSignIn => 'Sign in';

  @override
  String integSignInTitle(String name) {
    return 'Sign in to $name';
  }

  @override
  String get integSignInStarting => 'Starting…';

  @override
  String get integSignInWaiting =>
      'Finish signing in in your browser, then come back.';

  @override
  String get integSignInOpen => 'Open again';

  @override
  String integSignInDone(String name) {
    return 'Signed in to $name';
  }

  @override
  String get integSignInFailed => 'Sign-in did not finish.';

  @override
  String get integFallbacks => 'Fallback models';

  @override
  String get integFallbacksIntro =>
      'Tried in order when the main model fails or is rate-limited. Applies from the next message.';

  @override
  String get integFallbacksNone => 'No fallback models';

  @override
  String get integFallbackAdd => 'Add fallback';

  @override
  String get integFallbackCustom => 'custom endpoint';

  @override
  String get integMoveUp => 'Move up';

  @override
  String get integMoveDown => 'Move down';

  @override
  String get integOpenRouter => 'OpenRouter routing';

  @override
  String get integOpenRouterIntro =>
      'How OpenRouter picks the provider that serves a model.';

  @override
  String get integSortBy => 'Prefer';

  @override
  String get integSortDefault => 'Default';

  @override
  String get integSortPrice => 'Price';

  @override
  String get integSortThroughput => 'Speed';

  @override
  String get integSortLatency => 'Latency';

  @override
  String get integRoutingOnly => 'Only these providers';

  @override
  String get integRoutingIgnore => 'Never these providers';

  @override
  String get integRoutingOrder => 'Try in this order';

  @override
  String get integRoutingAny => 'Any provider';

  @override
  String get integRoutingNone => 'None';

  @override
  String get integProviderHint => 'Add a provider, e.g. anthropic';

  @override
  String get integRequireParameters => 'Full parameter support';

  @override
  String get integRequireParametersHint =>
      'Skip providers that ignore some settings';

  @override
  String get integDenyDataCollection => 'No data retention';

  @override
  String get integDenyDataCollectionHint =>
      'Skip providers that may store prompts';

  @override
  String get integRoutingRestartHint =>
      'Routing applies once the gateway restarts.';

  @override
  String get integSaved => 'Saved';

  @override
  String get integMcpUrlHint => 'https://';

  @override
  String get integMcpCommandHint => 'npx';

  @override
  String get libraryTitle => 'Library';

  @override
  String get libraryDateFilter => 'Filter by date';

  @override
  String get libraryAnyTime => 'Any time';

  @override
  String get libraryLastDay => 'Last 24 hours';

  @override
  String libraryLastDays(int days) {
    return 'Last $days days';
  }

  @override
  String get libraryLoading => 'Looking through the bots’ files…';

  @override
  String get libraryEmptyTitle => 'Nothing here yet';

  @override
  String get libraryEmptyMessage =>
      'Images and files your bots make or receive in chats show up here.';

  @override
  String get libraryFilterAll => 'All';

  @override
  String get libraryFilterImages => 'Images';

  @override
  String get libraryFilterDocuments => 'Documents';

  @override
  String get libraryFilterMedia => 'Audio & video';

  @override
  String get libraryFilterOther => 'Other';

  @override
  String libraryImages(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count images',
      one: '1 image',
    );
    return '$_temp0';
  }

  @override
  String libraryFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files',
      one: '1 file',
    );
    return '$_temp0';
  }

  @override
  String librarySizeBytes(int n) {
    return '$n B';
  }

  @override
  String librarySizeKb(String value) {
    return '$value KB';
  }

  @override
  String librarySizeMb(String value) {
    return '$value MB';
  }

  @override
  String libraryDeleteTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get libraryDeleteMessage =>
      'The file is removed from the bot’s Hermes folder. Chats that mention it keep the mention, but it won’t open any more.';

  @override
  String get libraryDelete => 'Delete';

  @override
  String get libraryDeleted => 'File deleted';

  @override
  String get libraryShare => 'Share or save';

  @override
  String get libraryAbout => 'About this file';

  @override
  String get libraryBot => 'Bot';

  @override
  String get libraryWhen => 'When';

  @override
  String get librarySize => 'Size';

  @override
  String get libraryFrom => 'From';

  @override
  String get libraryFromChat => 'A chat';

  @override
  String get libraryFromFolder => 'The bot’s files';

  @override
  String get libraryPath => 'Path';

  @override
  String get libraryOpenChat => 'Open the chat';

  @override
  String get libraryTooLarge =>
      'This file is too big to preview on the phone. You can still open it in another app.';

  @override
  String get libraryNoPreview =>
      'No preview for this kind of file. Open it in another app to see it.';

  @override
  String get libraryOpenIn => 'Open in another app';

  @override
  String get libraryLoadingFile => 'Loading the file…';

  @override
  String get webhooksTitle => 'Webhooks';

  @override
  String get webhooksAdd => 'Add a webhook';

  @override
  String webhooksIntro(String bot) {
    return 'A webhook is an address other services (GitHub, a form, a script) call when something happens. Each call starts a run of $bot with your prompt, filled in from what was sent.';
  }

  @override
  String webhooksOtherBot(String mainBot, String bot) {
    return 'Hermes runs every webhook as $mainBot, not as $bot. To have another bot answer, set the webhook up from the command line on the machine.';
  }

  @override
  String get webhooksOffTitle => 'Webhooks are off';

  @override
  String get webhooksOffMessage =>
      'Turn them on to add webhooks. Hermes restarts its gateway to start listening.';

  @override
  String get webhooksTurnOn => 'Turn on webhooks';

  @override
  String get webhooksTurnedOn => 'Webhooks turned on';

  @override
  String webhooksSection(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count webhooks',
      one: '1 webhook',
      zero: 'Webhooks',
    );
    return '$_temp0';
  }

  @override
  String get webhooksNone =>
      'No webhooks yet. Add one to give a service an address to call.';

  @override
  String webhooksLastRun(String when) {
    return 'Last run $when';
  }

  @override
  String webhooksEnabledLabel(String name) {
    return 'Webhook $name on';
  }

  @override
  String get webhooksRuns => 'Webhook runs';

  @override
  String webhooksRunTitle(String route) {
    return 'Webhook $route';
  }

  @override
  String get webhooksDeliverLog => 'Nowhere (keep in the log)';

  @override
  String get webhooksDeliverApp => 'This app';

  @override
  String get webhooksDeliverTelegram => 'Telegram';

  @override
  String get webhooksDeliverDiscord => 'Discord';

  @override
  String get webhooksDeliverSlack => 'Slack';

  @override
  String get webhooksDeliverEmail => 'Email';

  @override
  String get webhooksDeliverGithub => 'A GitHub comment';

  @override
  String get webhooksNotReachableTitle => 'Only reachable on the machine';

  @override
  String webhooksNotReachable(int port) {
    return 'Hermes listens for webhooks on port $port of the machine. This setup doesn’t publish that port, so services outside the machine can’t call it yet. To let them, publish the port (for example with Tailscale Serve for your tailnet only, or Tailscale Funnel or a reverse proxy for the internet); a webhook’s address is then that address plus its path. Your phone’s Tailscale connection doesn’t change this.';
  }

  @override
  String get webhooksReachableTitle => 'Reachable address';

  @override
  String webhooksReachable(String url) {
    return 'Services call webhooks at $url. Whether that address works from the internet or only inside your tailnet depends on how it was published.';
  }

  @override
  String webhooksDeleteTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get webhooksDeleteMessage =>
      'Services that call it will get an error from then on.';

  @override
  String get webhooksDelete => 'Delete';

  @override
  String get webhooksPathLabel => 'Path';

  @override
  String get webhooksUrlLabel => 'Address';

  @override
  String webhooksPathHelp(int port) {
    return 'Call this path on port $port of the machine, once that port is published.';
  }

  @override
  String get webhooksPromptLabel => 'Prompt';

  @override
  String get webhooksPromptDefault =>
      'Hermes’s default: the whole request is handed to the bot.';

  @override
  String get webhooksDeliverOnly =>
      'Sends the request on as it is, without asking the bot.';

  @override
  String get webhooksDetails => 'Details';

  @override
  String get webhooksDeliverLabel => 'Answer goes to';

  @override
  String get webhooksEventsLabel => 'Events';

  @override
  String get webhooksSignatureLabel => 'Signature check';

  @override
  String get webhooksSignatureAny => 'Generic';

  @override
  String get webhooksSecretLabel => 'Secret';

  @override
  String get webhooksSecretSet => 'Set (shown once when made)';

  @override
  String get webhooksSecretNone => 'None';

  @override
  String get webhooksShare => 'Share';

  @override
  String get webhooksCopy => 'Copy';

  @override
  String get webhooksCopied => 'Copied';

  @override
  String webhooksCreatedTitle(String name) {
    return 'Webhook $name added';
  }

  @override
  String get webhooksCreatedMessage =>
      'Copy the secret now: Hermes won’t show it again. The calling service signs each request with it.';

  @override
  String webhooksShareText(String url, String secret) {
    return 'Webhook address: $url\nSecret: $secret';
  }

  @override
  String get webhooksDone => 'Done';

  @override
  String get webhooksNewTitle => 'New webhook';

  @override
  String get webhooksCreate => 'Add';

  @override
  String get webhooksNameLabel => 'Name';

  @override
  String get webhooksNameHint => 'github-issues';

  @override
  String get webhooksNameHelp =>
      'Part of the address. Lowercase letters, digits, - and _.';

  @override
  String get webhooksNameBad =>
      'Use lowercase letters, digits, - and _, starting with a letter or digit.';

  @override
  String get webhooksDescriptionLabel => 'Description (optional)';

  @override
  String get webhooksDescriptionHint => 'What calls it and why';

  @override
  String webhooksPromptHint(String title, String sender) {
    return 'New issue $title by $sender';
  }

  @override
  String webhooksPromptHelp(String field, String raw) {
    return 'What the bot is asked each time. Put a field of the request in braces, like $field; $raw is the whole request.';
  }

  @override
  String get webhooksDeliverAppHelp =>
      'The answer comes to this app as a notification from the main bot.';

  @override
  String get webhooksDeliverLogHelp =>
      'The bot still runs; you can read its answer in the run’s chat.';

  @override
  String get webhooksDeliverPlatformHelp =>
      'That platform must be connected in Integrations. Without a chat ID the answer goes to its home channel.';

  @override
  String get webhooksChatIdLabel => 'Chat ID (optional)';

  @override
  String get webhooksChatIdHint => 'Home channel';

  @override
  String get webhooksSigGeneric => 'Generic (HMAC-SHA256)';

  @override
  String get webhooksSigGithub => 'GitHub';

  @override
  String get webhooksSigGitlab => 'GitLab';

  @override
  String get webhooksSigLinear => 'Linear';

  @override
  String get webhooksSignatureHelp =>
      'Pick the service that calls it so Hermes checks its signature the way that service signs.';

  @override
  String get webhooksEventsHint => 'issues, pull_request';

  @override
  String get webhooksEventsHelp =>
      'Comma-separated. Leave empty to accept every event.';

  @override
  String get usageTitle => 'Usage';

  @override
  String get usageDay => '24 hours';

  @override
  String usageDays(int days) {
    return '$days days';
  }

  @override
  String get usageLoading => 'Adding up usage…';

  @override
  String get usageTokensIn => 'Tokens in';

  @override
  String get usageTokensOut => 'Tokens out';

  @override
  String get usageEstCost => 'Est. cost';

  @override
  String get usageChats => 'Chats';

  @override
  String get usageModelCalls => 'Model calls';

  @override
  String get usageEstimateNote =>
      'Hermes’s own estimate from its chat records. It leaves out some background calls and retries, so your provider’s bill is the real figure.';

  @override
  String usageUnpricedNote(String tokens) {
    return '$tokens tokens were on models Hermes has no price for; they count as \$0.';
  }

  @override
  String usageActualNote(String cost) {
    return 'Providers reported $cost actually charged.';
  }

  @override
  String usageBotsMissing(String bots) {
    return 'Couldn’t read usage for $bots; the totals leave them out.';
  }

  @override
  String get usageEmptyTitle => 'No usage in this period';

  @override
  String get usageEmptyMessage =>
      'Chats and tasks that call a model show up here.';

  @override
  String get usagePerDay => 'Per day';

  @override
  String get usagePerBot => 'Per bot';

  @override
  String get usagePerModel => 'Per model';

  @override
  String usageTokensCost(String tokens, String cost) {
    return '$tokens tokens · $cost';
  }

  @override
  String get usageNoPrice => 'no price';

  @override
  String get usageUnavailable => 'Couldn’t read';

  @override
  String get usageChartHint => 'Tokens per day. Tap a bar for its numbers.';

  @override
  String usageBarLabel(String day, String tokens, String cost) {
    return '$day: $tokens tokens, $cost';
  }

  @override
  String usageBotValue(String tokens, String cost) {
    return '30 days: $tokens tokens · $cost';
  }

  @override
  String get hermesConnectTitle => 'Add a Hermes machine';

  @override
  String get hermesConnectIntro =>
      'Your bots live in Hermes on a machine you run. Enter its Web Access address, or scan the QR code it shows.';

  @override
  String get hermesConnectAddress => 'Hermes address';

  @override
  String get hermesConnectScan => 'Scan QR code';

  @override
  String get hermesConnectScanHint =>
      'Point the camera at the QR code that holds your Hermes address.';

  @override
  String get hermesConnectTypeInstead => 'Type the address instead';

  @override
  String get hermesConnectContinue => 'Continue';

  @override
  String get hermesConnectChecking => 'Looking for Hermes…';

  @override
  String get hermesConnectInvalidAddress =>
      'Enter the address of your Hermes, like hermes.example.com.';

  @override
  String get hermesConnectInvalidQr =>
      'That QR code does not hold a Hermes address.';

  @override
  String get hermesConnectNotHermes =>
      'That address answered, but not as Hermes. Check the address, and that Web Access is on.';

  @override
  String get hermesConnectUnreachable =>
      'Could not reach Hermes. Check the address and your connection.';

  @override
  String hermesConnectTooOld(String version, String min) {
    return 'This Hermes is version $version. The app needs $min or newer.';
  }

  @override
  String get hermesConnectGuideBody =>
      'Turn on Web Access with sign-in in Hermes, and make it reachable from this phone (Tailscale works). Then enter its address here.';

  @override
  String get hermesSignInTitle => 'Sign in to Hermes';

  @override
  String hermesSignInOn(String host, String version) {
    return '$host · Hermes $version';
  }

  @override
  String get hermesSignInUsername => 'Username';

  @override
  String get hermesSignInPassword => 'Password';

  @override
  String get hermesSignInSubmit => 'Sign in';

  @override
  String hermesSignInWith(String provider) {
    return 'Sign in with $provider';
  }

  @override
  String get hermesSignInUseToken => 'Use an access token instead';

  @override
  String get hermesSignInUsePassword => 'Use a username and password';

  @override
  String get hermesSignInToken => 'Access token';

  @override
  String get hermesSignInTokenHint =>
      'HERMES_DASHBOARD_SESSION_TOKEN on the machine';

  @override
  String get hermesSignInWorking => 'Signing in…';

  @override
  String get hermesSignInBrowserWaiting =>
      'Finish signing in in your browser, then come back here.';

  @override
  String get hermesSignInEmpty => 'Enter your username and password.';

  @override
  String get hermesSignInRefused =>
      'Hermes did not accept that username and password.';

  @override
  String get hermesSignInTokenRefused => 'Hermes did not accept that token.';

  @override
  String get hermesSignInRateLimited =>
      'Too many tries. Wait a minute and try again.';

  @override
  String get hermesSignInCancelled =>
      'The sign-in in the browser was not finished. Try again.';

  @override
  String get hermesSignInNoOptions =>
      'This Hermes offers no sign-in this app can use. Turn on Web Access sign-in on the machine.';

  @override
  String get hermesSignInFailed => 'Signing in did not work. Try again.';

  @override
  String get hermesSignInOtherAddress => 'Use another address';

  @override
  String get hermesSignInBrowserDoneTitle => 'Signed in';

  @override
  String get hermesSignInBrowserDoneMessage =>
      'You can go back to botbotbot now.';

  @override
  String get hermesSignedOutMessage => 'Sign in again to continue.';

  @override
  String get notificationActionAnswer => 'Answer';

  @override
  String get notificationAnswerHint => 'Your answer';

  @override
  String get notificationOutcomeAnswered => 'Answer sent';

  @override
  String get notificationReplyFailedBody =>
      'A reply didn\'t finish. Tap to see what happened.';

  @override
  String get notificationInputBody =>
      'Your bot needs something from you. Tap to open it.';

  @override
  String get notificationSystemTitle => 'Hermes';

  @override
  String get notificationSystemBody => 'Hermes is restarting, or is back.';

  @override
  String get notificationCreditsBody =>
      'Your bot ran out of credits. Tap to open.';

  @override
  String get devicesHermesIntro =>
      'Hermes keeps no list of phones. Each phone signs in on its own, and only this one is shown here.';

  @override
  String get devicesHermesPassword => 'Signed in with a username and password';

  @override
  String get devicesHermesBrowser => 'Signed in with a login provider';

  @override
  String get devicesHermesToken => 'Signed in with an access token';

  @override
  String devicesHermesUser(String user) {
    return 'As $user';
  }

  @override
  String devicesHermesNotifications(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Notifications from $count bots',
      one: 'Notifications from 1 bot',
      zero: 'No notifications yet',
    );
    return '$_temp0';
  }

  @override
  String get devicesHermesOtherPhones =>
      'To sign out another phone, sign out on that phone, or change your password on Hermes.';

  @override
  String get devicesHermesSignOut => 'Sign out';

  @override
  String get devicesHermesSignOutTitle => 'Sign this phone out?';

  @override
  String get devicesHermesSignOutMessage =>
      'This phone stops getting notifications from this machine and goes back to sign-in. Your bots and chats stay on Hermes.';

  @override
  String get devicesHermesSignOutFailed => 'Couldn\'t sign out. Try again.';
}
