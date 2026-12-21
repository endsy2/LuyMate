import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_km.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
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
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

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
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates = <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en'), Locale('km')];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'LuyMate'**
  String get appTitle;

  /// No description provided for @homeGreeting.
  ///
  /// In en, this message translates to:
  /// **'Track your money in Khmer or English'**
  String get homeGreeting;

  /// Card title for the total spent today
  ///
  /// In en, this message translates to:
  /// **'Today\'s spending'**
  String get todaySpending;

  /// No description provided for @apiStatus.
  ///
  /// In en, this message translates to:
  /// **'Server'**
  String get apiStatus;

  /// No description provided for @apiOnline.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get apiOnline;

  /// No description provided for @apiOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get apiOffline;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @languageKhmer.
  ///
  /// In en, this message translates to:
  /// **'ភាសាខ្មែរ'**
  String get languageKhmer;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @assistantComingSoon.
  ///
  /// In en, this message translates to:
  /// **'Voice assistant coming soon'**
  String get assistantComingSoon;

  /// No description provided for @errorNetwork.
  ///
  /// In en, this message translates to:
  /// **'Can\'t reach the server. Check your connection.'**
  String get errorNetwork;

  /// No description provided for @errorTimeout.
  ///
  /// In en, this message translates to:
  /// **'The server took too long. Please try again.'**
  String get errorTimeout;

  /// No description provided for @errorUnauthenticated.
  ///
  /// In en, this message translates to:
  /// **'Your session expired. Signing you in again…'**
  String get errorUnauthenticated;

  /// No description provided for @errorAiUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The assistant is unavailable right now. Please try again later.'**
  String get errorAiUnavailable;

  /// No description provided for @errorAiQuota.
  ///
  /// In en, this message translates to:
  /// **'You\'ve reached today\'s assistant limit. Try again tomorrow.'**
  String get errorAiQuota;

  /// No description provided for @errorDraftExpired.
  ///
  /// In en, this message translates to:
  /// **'This preview expired. Please ask again.'**
  String get errorDraftExpired;

  /// No description provided for @errorCurrencyMismatch.
  ///
  /// In en, this message translates to:
  /// **'That currency doesn\'t match the wallet.'**
  String get errorCurrencyMismatch;

  /// No description provided for @errorValidation.
  ///
  /// In en, this message translates to:
  /// **'Some information is missing or invalid.'**
  String get errorValidation;

  /// No description provided for @errorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get errorGeneric;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @assistantTitle.
  ///
  /// In en, this message translates to:
  /// **'Assistant'**
  String get assistantTitle;

  /// No description provided for @assistantHint.
  ///
  /// In en, this message translates to:
  /// **'Type or say things like \"I spent 12000 riel on lunch\" or ask \"How much did I spend this month?\"'**
  String get assistantHint;

  /// No description provided for @assistantInputHint.
  ///
  /// In en, this message translates to:
  /// **'Type an expense or a question'**
  String get assistantInputHint;

  /// No description provided for @send.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get send;

  /// No description provided for @muteReplies.
  ///
  /// In en, this message translates to:
  /// **'Mute spoken replies'**
  String get muteReplies;

  /// No description provided for @unmuteReplies.
  ///
  /// In en, this message translates to:
  /// **'Turn on spoken replies'**
  String get unmuteReplies;

  /// No description provided for @enterManually.
  ///
  /// In en, this message translates to:
  /// **'Enter manually'**
  String get enterManually;

  /// No description provided for @audioUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Spoken reply unavailable; showing text.'**
  String get audioUnavailable;

  /// No description provided for @reviewAndConfirm.
  ///
  /// In en, this message translates to:
  /// **'Please review and confirm'**
  String get reviewAndConfirm;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @saved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get saved;

  /// No description provided for @kindExpense.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get kindExpense;

  /// No description provided for @kindIncome.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get kindIncome;

  /// No description provided for @amount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get amount;

  /// No description provided for @category.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get category;

  /// No description provided for @note.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get note;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @invalidAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount greater than zero'**
  String get invalidAmount;

  /// No description provided for @playReply.
  ///
  /// In en, this message translates to:
  /// **'Play reply'**
  String get playReply;

  /// No description provided for @voiceTooShort.
  ///
  /// In en, this message translates to:
  /// **'That was too short. Hold on and speak a little longer.'**
  String get voiceTooShort;

  /// No description provided for @micPermissionTitle.
  ///
  /// In en, this message translates to:
  /// **'Microphone needed'**
  String get micPermissionTitle;

  /// No description provided for @micPermissionBody.
  ///
  /// In en, this message translates to:
  /// **'LuyMate needs the microphone to hear your voice commands. You can allow it in Settings, or enter the transaction manually.'**
  String get micPermissionBody;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @voiceRecording.
  ///
  /// In en, this message translates to:
  /// **'Recording… {seconds}s'**
  String voiceRecording(String seconds);

  /// No description provided for @voiceStopAndSend.
  ///
  /// In en, this message translates to:
  /// **'Stop and send'**
  String get voiceStopAndSend;

  /// No description provided for @voiceSending.
  ///
  /// In en, this message translates to:
  /// **'Sending your voice…'**
  String get voiceSending;

  /// No description provided for @voiceStart.
  ///
  /// In en, this message translates to:
  /// **'Speak'**
  String get voiceStart;

  /// No description provided for @errorAudioTooLarge.
  ///
  /// In en, this message translates to:
  /// **'The recording is too long. Please keep it under one minute.'**
  String get errorAudioTooLarge;

  /// No description provided for @errorAudioUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This recording format isn\'t supported.'**
  String get errorAudioUnsupported;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @more.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get more;

  /// No description provided for @recent.
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get recent;

  /// No description provided for @seeAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get seeAll;

  /// No description provided for @openAssistant.
  ///
  /// In en, this message translates to:
  /// **'Open the assistant'**
  String get openAssistant;

  /// No description provided for @wallets.
  ///
  /// In en, this message translates to:
  /// **'Wallets'**
  String get wallets;

  /// No description provided for @wallet.
  ///
  /// In en, this message translates to:
  /// **'Wallet'**
  String get wallet;

  /// No description provided for @newWallet.
  ///
  /// In en, this message translates to:
  /// **'New wallet'**
  String get newWallet;

  /// No description provided for @walletName.
  ///
  /// In en, this message translates to:
  /// **'Wallet name'**
  String get walletName;

  /// No description provided for @openingBalance.
  ///
  /// In en, this message translates to:
  /// **'Opening balance'**
  String get openingBalance;

  /// No description provided for @rename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get rename;

  /// No description provided for @archive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get archive;

  /// No description provided for @unarchive.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get unarchive;

  /// No description provided for @archived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get archived;

  /// No description provided for @riel.
  ///
  /// In en, this message translates to:
  /// **'Riel'**
  String get riel;

  /// No description provided for @dollar.
  ///
  /// In en, this message translates to:
  /// **'Dollar'**
  String get dollar;

  /// No description provided for @nameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a name (up to 40 characters)'**
  String get nameRequired;

  /// No description provided for @invalidOpeningBalance.
  ///
  /// In en, this message translates to:
  /// **'Enter zero or more. Riel has no decimals; dollars have at most 2.'**
  String get invalidOpeningBalance;

  /// No description provided for @history.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get history;

  /// No description provided for @noTransactions.
  ///
  /// In en, this message translates to:
  /// **'No transactions yet'**
  String get noTransactions;

  /// No description provided for @deleteTransaction.
  ///
  /// In en, this message translates to:
  /// **'Delete this transaction?'**
  String get deleteTransaction;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @addTransaction.
  ///
  /// In en, this message translates to:
  /// **'Add transaction'**
  String get addTransaction;

  /// No description provided for @editTransaction.
  ///
  /// In en, this message translates to:
  /// **'Edit transaction'**
  String get editTransaction;

  /// No description provided for @date.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get date;

  /// No description provided for @chooseCategory.
  ///
  /// In en, this message translates to:
  /// **'Choose a category'**
  String get chooseCategory;

  /// No description provided for @newCategory.
  ///
  /// In en, this message translates to:
  /// **'New category'**
  String get newCategory;

  /// No description provided for @nameKhmer.
  ///
  /// In en, this message translates to:
  /// **'Name in Khmer'**
  String get nameKhmer;

  /// No description provided for @nameEnglish.
  ///
  /// In en, this message translates to:
  /// **'Name in English'**
  String get nameEnglish;

  /// No description provided for @invalidAmountKhr.
  ///
  /// In en, this message translates to:
  /// **'Riel amounts are whole numbers greater than zero'**
  String get invalidAmountKhr;

  /// No description provided for @insights.
  ///
  /// In en, this message translates to:
  /// **'Insights'**
  String get insights;

  /// No description provided for @thisMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get thisMonth;

  /// No description provided for @lastMonth.
  ///
  /// In en, this message translates to:
  /// **'Last month'**
  String get lastMonth;

  /// No description provided for @byCategory.
  ///
  /// In en, this message translates to:
  /// **'Spending by category this month'**
  String get byCategory;

  /// No description provided for @noSpending.
  ///
  /// In en, this message translates to:
  /// **'No spending yet'**
  String get noSpending;

  /// No description provided for @compareTitle.
  ///
  /// In en, this message translates to:
  /// **'This month vs last month'**
  String get compareTitle;

  /// No description provided for @scanReceipt.
  ///
  /// In en, this message translates to:
  /// **'Scan a receipt'**
  String get scanReceipt;

  /// No description provided for @takePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get takePhoto;

  /// No description provided for @chooseFromGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get chooseFromGallery;

  /// No description provided for @cameraPermissionTitle.
  ///
  /// In en, this message translates to:
  /// **'Camera needed'**
  String get cameraPermissionTitle;

  /// No description provided for @cameraPermissionBody.
  ///
  /// In en, this message translates to:
  /// **'LuyMate needs the camera to read your receipt. You can allow it in Settings, or enter the transaction manually.'**
  String get cameraPermissionBody;

  /// No description provided for @keepReceiptTitle.
  ///
  /// In en, this message translates to:
  /// **'Keep this photo?'**
  String get keepReceiptTitle;

  /// No description provided for @keepReceiptBody.
  ///
  /// In en, this message translates to:
  /// **'LuyMate can keep the receipt photo for 30 days so you can look at it again. It is deleted after that, or when you delete your account.'**
  String get keepReceiptBody;

  /// No description provided for @keepReceiptYes.
  ///
  /// In en, this message translates to:
  /// **'Keep for 30 days'**
  String get keepReceiptYes;

  /// No description provided for @keepReceiptNo.
  ///
  /// In en, this message translates to:
  /// **'Don\'t keep'**
  String get keepReceiptNo;

  /// No description provided for @receiptTooLarge.
  ///
  /// In en, this message translates to:
  /// **'That image is too large. Please try another photo.'**
  String get receiptTooLarge;

  /// No description provided for @savedOffline.
  ///
  /// In en, this message translates to:
  /// **'Saved on this phone. It will sync when you\'re back online.'**
  String get savedOffline;

  /// No description provided for @offlineCached.
  ///
  /// In en, this message translates to:
  /// **'Offline: showing the last saved data.'**
  String get offlineCached;

  /// No description provided for @pendingSync.
  ///
  /// In en, this message translates to:
  /// **'{count} waiting to sync'**
  String pendingSync(String count);

  /// No description provided for @syncConflict.
  ///
  /// In en, this message translates to:
  /// **'Could not sync: {reason}'**
  String syncConflict(String reason);

  /// No description provided for @discard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discard;

  /// No description provided for @deleteAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete my account and data'**
  String get deleteAccountTitle;

  /// No description provided for @deleteAccountBody.
  ///
  /// In en, this message translates to:
  /// **'This permanently deletes your wallets, transactions and settings from the server and this phone. It cannot be undone.'**
  String get deleteAccountBody;

  /// No description provided for @accountDeleted.
  ///
  /// In en, this message translates to:
  /// **'Your account and data were deleted.'**
  String get accountDeleted;

  /// No description provided for @budgets.
  ///
  /// In en, this message translates to:
  /// **'Budgets'**
  String get budgets;

  /// No description provided for @newBudget.
  ///
  /// In en, this message translates to:
  /// **'New budget'**
  String get newBudget;

  /// No description provided for @noBudgets.
  ///
  /// In en, this message translates to:
  /// **'No budgets yet'**
  String get noBudgets;

  /// No description provided for @monthlyLimit.
  ///
  /// In en, this message translates to:
  /// **'Monthly limit'**
  String get monthlyLimit;

  /// No description provided for @overBudget.
  ///
  /// In en, this message translates to:
  /// **'Over budget'**
  String get overBudget;

  /// No description provided for @nearBudget.
  ///
  /// In en, this message translates to:
  /// **'Almost at limit'**
  String get nearBudget;

  /// No description provided for @withinBudget.
  ///
  /// In en, this message translates to:
  /// **'On track'**
  String get withinBudget;

  /// No description provided for @spentOfLimit.
  ///
  /// In en, this message translates to:
  /// **'{spent} of {limit}'**
  String spentOfLimit(String spent, String limit);

  /// No description provided for @remainingAmount.
  ///
  /// In en, this message translates to:
  /// **'{amount} left'**
  String remainingAmount(String amount);

  /// No description provided for @overBy.
  ///
  /// In en, this message translates to:
  /// **'Over by {amount}'**
  String overBy(String amount);

  /// No description provided for @goals.
  ///
  /// In en, this message translates to:
  /// **'Savings goals'**
  String get goals;

  /// No description provided for @newGoal.
  ///
  /// In en, this message translates to:
  /// **'New goal'**
  String get newGoal;

  /// No description provided for @goalReached.
  ///
  /// In en, this message translates to:
  /// **'Congratulations! You reached your goal'**
  String get goalReached;

  /// No description provided for @noGoals.
  ///
  /// In en, this message translates to:
  /// **'No savings goals yet'**
  String get noGoals;

  /// No description provided for @goalName.
  ///
  /// In en, this message translates to:
  /// **'Goal name'**
  String get goalName;

  /// No description provided for @target.
  ///
  /// In en, this message translates to:
  /// **'Target'**
  String get target;

  /// No description provided for @contribute.
  ///
  /// In en, this message translates to:
  /// **'Add savings'**
  String get contribute;

  /// No description provided for @savedOfTarget.
  ///
  /// In en, this message translates to:
  /// **'{saved} saved of {target}'**
  String savedOfTarget(String saved, String target);

  /// No description provided for @transferPreview.
  ///
  /// In en, this message translates to:
  /// **'Move {amount} from {from} to {to}'**
  String transferPreview(String amount, String from, String to);

  /// No description provided for @willDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete: {item}'**
  String willDelete(String item);

  /// No description provided for @willChange.
  ///
  /// In en, this message translates to:
  /// **'Change: {before} → {after}'**
  String willChange(String before, String after);

  /// No description provided for @draftDiscarded.
  ///
  /// In en, this message translates to:
  /// **'Discarded. Nothing was saved.'**
  String get draftDiscarded;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['en', 'km'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'km':
      return AppLocalizationsKm();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
