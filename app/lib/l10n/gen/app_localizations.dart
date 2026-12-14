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

  /// Placeholder on the pairing screen until pairing is built.
  ///
  /// In en, this message translates to:
  /// **'Pairing by QR code or link comes in the next update.'**
  String get pairingComingSoon;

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

  /// How push notifications are delivered in this build, shown in settings.
  ///
  /// In en, this message translates to:
  /// **'{status, select, unifiedPushNotSetUp{UnifiedPush, not set up yet} storeNotAvailable{Not available yet in this build} other{Unknown}}'**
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
