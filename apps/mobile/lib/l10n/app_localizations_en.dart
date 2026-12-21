// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'LuyMate';

  @override
  String get homeGreeting => 'Track your money in Khmer or English';

  @override
  String get todaySpending => 'Today\'s spending';

  @override
  String get apiStatus => 'Server';

  @override
  String get apiOnline => 'Online';

  @override
  String get apiOffline => 'Offline';

  @override
  String get settings => 'Settings';

  @override
  String get language => 'Language';

  @override
  String get languageKhmer => 'ភាសាខ្មែរ';

  @override
  String get languageEnglish => 'English';

  @override
  String get assistantComingSoon => 'Voice assistant coming soon';

  @override
  String get errorNetwork => 'Can\'t reach the server. Check your connection.';

  @override
  String get errorTimeout => 'The server took too long. Please try again.';

  @override
  String get errorUnauthenticated => 'Your session expired. Signing you in again…';

  @override
  String get errorAiUnavailable => 'The assistant is unavailable right now. Please try again later.';

  @override
  String get errorAiQuota => 'You\'ve reached today\'s assistant limit. Try again tomorrow.';

  @override
  String get errorDraftExpired => 'This preview expired. Please ask again.';

  @override
  String get errorCurrencyMismatch => 'That currency doesn\'t match the wallet.';

  @override
  String get errorValidation => 'Some information is missing or invalid.';

  @override
  String get errorGeneric => 'Something went wrong. Please try again.';

  @override
  String get retry => 'Retry';

  @override
  String get assistantTitle => 'Assistant';

  @override
  String get assistantHint =>
      'Type or say things like \"I spent 12000 riel on lunch\" or ask \"How much did I spend this month?\"';

  @override
  String get assistantInputHint => 'Type an expense or a question';

  @override
  String get send => 'Send';

  @override
  String get muteReplies => 'Mute spoken replies';

  @override
  String get unmuteReplies => 'Turn on spoken replies';

  @override
  String get enterManually => 'Enter manually';

  @override
  String get audioUnavailable => 'Spoken reply unavailable; showing text.';

  @override
  String get reviewAndConfirm => 'Please review and confirm';

  @override
  String get edit => 'Edit';

  @override
  String get confirm => 'Confirm';

  @override
  String get saved => 'Saved';

  @override
  String get kindExpense => 'Expense';

  @override
  String get kindIncome => 'Income';

  @override
  String get amount => 'Amount';

  @override
  String get category => 'Category';

  @override
  String get note => 'Note';

  @override
  String get save => 'Save';

  @override
  String get invalidAmount => 'Enter an amount greater than zero';

  @override
  String get playReply => 'Play reply';

  @override
  String get voiceTooShort => 'That was too short. Hold on and speak a little longer.';

  @override
  String get micPermissionTitle => 'Microphone needed';

  @override
  String get micPermissionBody =>
      'LuyMate needs the microphone to hear your voice commands. You can allow it in Settings, or enter the transaction manually.';

  @override
  String get close => 'Close';

  @override
  String get cancel => 'Cancel';

  @override
  String voiceRecording(String seconds) {
    return 'Recording… ${seconds}s';
  }

  @override
  String get voiceStopAndSend => 'Stop and send';

  @override
  String get voiceSending => 'Sending your voice…';

  @override
  String get voiceStart => 'Speak';

  @override
  String get errorAudioTooLarge => 'The recording is too long. Please keep it under one minute.';

  @override
  String get errorAudioUnsupported => 'This recording format isn\'t supported.';

  @override
  String get navHome => 'Home';

  @override
  String get more => 'More';

  @override
  String get recent => 'Recent';

  @override
  String get seeAll => 'See all';

  @override
  String get openAssistant => 'Open the assistant';

  @override
  String get wallets => 'Wallets';

  @override
  String get wallet => 'Wallet';

  @override
  String get newWallet => 'New wallet';

  @override
  String get walletName => 'Wallet name';

  @override
  String get openingBalance => 'Opening balance';

  @override
  String get rename => 'Rename';

  @override
  String get archive => 'Archive';

  @override
  String get unarchive => 'Restore';

  @override
  String get archived => 'Archived';

  @override
  String get riel => 'Riel';

  @override
  String get dollar => 'Dollar';

  @override
  String get nameRequired => 'Enter a name (up to 40 characters)';

  @override
  String get invalidOpeningBalance => 'Enter zero or more. Riel has no decimals; dollars have at most 2.';

  @override
  String get history => 'History';

  @override
  String get noTransactions => 'No transactions yet';

  @override
  String get deleteTransaction => 'Delete this transaction?';

  @override
  String get delete => 'Delete';

  @override
  String get addTransaction => 'Add transaction';

  @override
  String get editTransaction => 'Edit transaction';

  @override
  String get date => 'Date';

  @override
  String get chooseCategory => 'Choose a category';

  @override
  String get newCategory => 'New category';

  @override
  String get nameKhmer => 'Name in Khmer';

  @override
  String get nameEnglish => 'Name in English';

  @override
  String get invalidAmountKhr => 'Riel amounts are whole numbers greater than zero';

  @override
  String get insights => 'Insights';

  @override
  String get thisMonth => 'This month';

  @override
  String get lastMonth => 'Last month';

  @override
  String get byCategory => 'Spending by category this month';

  @override
  String get noSpending => 'No spending yet';

  @override
  String get compareTitle => 'This month vs last month';

  @override
  String get scanReceipt => 'Scan a receipt';

  @override
  String get takePhoto => 'Take a photo';

  @override
  String get chooseFromGallery => 'Choose from gallery';

  @override
  String get cameraPermissionTitle => 'Camera needed';

  @override
  String get cameraPermissionBody =>
      'LuyMate needs the camera to read your receipt. You can allow it in Settings, or enter the transaction manually.';

  @override
  String get keepReceiptTitle => 'Keep this photo?';

  @override
  String get keepReceiptBody =>
      'LuyMate can keep the receipt photo for 30 days so you can look at it again. It is deleted after that, or when you delete your account.';

  @override
  String get keepReceiptYes => 'Keep for 30 days';

  @override
  String get keepReceiptNo => 'Don\'t keep';

  @override
  String get receiptTooLarge => 'That image is too large. Please try another photo.';

  @override
  String get savedOffline => 'Saved on this phone. It will sync when you\'re back online.';

  @override
  String get offlineCached => 'Offline: showing the last saved data.';

  @override
  String pendingSync(String count) {
    return '$count waiting to sync';
  }

  @override
  String syncConflict(String reason) {
    return 'Could not sync: $reason';
  }

  @override
  String get discard => 'Discard';

  @override
  String get deleteAccountTitle => 'Delete my account and data';

  @override
  String get deleteAccountBody =>
      'This permanently deletes your wallets, transactions and settings from the server and this phone. It cannot be undone.';

  @override
  String get accountDeleted => 'Your account and data were deleted.';

  @override
  String get budgets => 'Budgets';

  @override
  String get newBudget => 'New budget';

  @override
  String get noBudgets => 'No budgets yet';

  @override
  String get monthlyLimit => 'Monthly limit';

  @override
  String get overBudget => 'Over budget';

  @override
  String get nearBudget => 'Almost at limit';

  @override
  String get withinBudget => 'On track';

  @override
  String spentOfLimit(String spent, String limit) {
    return '$spent of $limit';
  }

  @override
  String remainingAmount(String amount) {
    return '$amount left';
  }

  @override
  String overBy(String amount) {
    return 'Over by $amount';
  }

  @override
  String get goals => 'Savings goals';

  @override
  String get newGoal => 'New goal';

  @override
  String get goalReached => 'Congratulations! You reached your goal';

  @override
  String get noGoals => 'No savings goals yet';

  @override
  String get goalName => 'Goal name';

  @override
  String get target => 'Target';

  @override
  String get contribute => 'Add savings';

  @override
  String savedOfTarget(String saved, String target) {
    return '$saved saved of $target';
  }

  @override
  String transferPreview(String amount, String from, String to) {
    return 'Move $amount from $from to $to';
  }

  @override
  String willDelete(String item) {
    return 'Delete: $item';
  }

  @override
  String willChange(String before, String after) {
    return 'Change: $before → $after';
  }

  @override
  String get draftDiscarded => 'Discarded. Nothing was saved.';
}
