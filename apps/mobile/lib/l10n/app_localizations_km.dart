// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Khmer Central Khmer (`km`).
class AppLocalizationsKm extends AppLocalizations {
  AppLocalizationsKm([String locale = 'km']) : super(locale);

  @override
  String get appTitle => 'LuyMate';

  @override
  String get homeGreeting => 'កត់ត្រាលុយរបស់អ្នកជាភាសាខ្មែរ ឬអង់គ្លេស';

  @override
  String get todaySpending => 'ចំណាយថ្ងៃនេះ';

  @override
  String get apiStatus => 'ម៉ាស៊ីនមេ';

  @override
  String get apiOnline => 'ដំណើរការ';

  @override
  String get apiOffline => 'មិនដំណើរការ';

  @override
  String get settings => 'ការកំណត់';

  @override
  String get language => 'ភាសា';

  @override
  String get languageKhmer => 'ភាសាខ្មែរ';

  @override
  String get languageEnglish => 'English';

  @override
  String get assistantComingSoon => 'ជំនួយការសំឡេងនឹងមកដល់ឆាប់ៗ';

  @override
  String get errorNetwork => 'មិនអាចភ្ជាប់ទៅម៉ាស៊ីនមេបានទេ។ សូមពិនិត្យអ៊ីនធឺណិត។';

  @override
  String get errorTimeout => 'ម៉ាស៊ីនមេឆ្លើយយឺតពេក។ សូមព្យាយាមម្តងទៀត។';

  @override
  String get errorUnauthenticated => 'វគ្គរបស់អ្នកផុតកំណត់។ កំពុងចូលម្តងទៀត…';

  @override
  String get errorAiUnavailable => 'ជំនួយការមិនអាចប្រើបានឥឡូវនេះទេ។ សូមព្យាយាមម្តងទៀតពេលក្រោយ។';

  @override
  String get errorAiQuota => 'អ្នកបានប្រើជំនួយការគ្រប់ចំនួនសម្រាប់ថ្ងៃនេះហើយ។ សូមព្យាយាមម្តងទៀតថ្ងៃស្អែក។';

  @override
  String get errorDraftExpired => 'ការមើលជាមុននេះផុតកំណត់ហើយ។ សូមសួរម្តងទៀត។';

  @override
  String get errorCurrencyMismatch => 'រូបិយប័ណ្ណមិនត្រូវនឹងកាបូបទេ។';

  @override
  String get errorValidation => 'ព័ត៌មានខ្លះខ្វះ ឬមិនត្រឹមត្រូវ។';

  @override
  String get errorGeneric => 'មានបញ្ហាអ្វីមួយ។ សូមព្យាយាមម្តងទៀត។';

  @override
  String get retry => 'ព្យាយាមម្តងទៀត';

  @override
  String get assistantTitle => 'ជំនួយការ';

  @override
  String get assistantHint => 'សរសេរ ឬនិយាយ ឧ. «ថ្ងៃនេះចាយ ១២០០០ រៀល ទិញបាយ» ឬសួរ «ខែនេះចាយអស់ប៉ុន្មាន?»';

  @override
  String get assistantInputHint => 'សរសេរការចំណាយ ឬសំណួរ';

  @override
  String get send => 'ផ្ញើ';

  @override
  String get muteReplies => 'បិទសំឡេងឆ្លើយតប';

  @override
  String get unmuteReplies => 'បើកសំឡេងឆ្លើយតប';

  @override
  String get enterManually => 'បញ្ចូលដោយដៃ';

  @override
  String get audioUnavailable => 'មិនអាចចាក់សំឡេងបាន បង្ហាញជាអក្សរ។';

  @override
  String get reviewAndConfirm => 'សូមពិនិត្យ និងបញ្ជាក់';

  @override
  String get edit => 'កែ';

  @override
  String get confirm => 'បញ្ជាក់';

  @override
  String get saved => 'បានរក្សាទុក';

  @override
  String get kindExpense => 'ចំណាយ';

  @override
  String get kindIncome => 'ចំណូល';

  @override
  String get amount => 'ចំនួនទឹកប្រាក់';

  @override
  String get category => 'ប្រភេទ';

  @override
  String get note => 'កំណត់ចំណាំ';

  @override
  String get save => 'រក្សាទុក';

  @override
  String get invalidAmount => 'សូមបញ្ចូលចំនួនធំជាងសូន្យ';

  @override
  String get playReply => 'ចាក់ចម្លើយ';

  @override
  String get voiceTooShort => 'ខ្លីពេក។ សូមនិយាយឱ្យវែងជាងនេះបន្តិច។';

  @override
  String get micPermissionTitle => 'ត្រូវការមីក្រូហ្វូន';

  @override
  String get micPermissionBody =>
      'LuyMate ត្រូវការមីក្រូហ្វូន ដើម្បីស្តាប់ពាក្យបញ្ជាសំឡេងរបស់អ្នក។ អ្នកអាចអនុញ្ញាតនៅក្នុងការកំណត់ ឬបញ្ចូលប្រតិបត្តិការដោយដៃ។';

  @override
  String get close => 'បិទ';

  @override
  String get cancel => 'បោះបង់';

  @override
  String voiceRecording(String seconds) {
    return 'កំពុងថត… $seconds វិនាទី';
  }

  @override
  String get voiceStopAndSend => 'ឈប់ ហើយផ្ញើ';

  @override
  String get voiceSending => 'កំពុងផ្ញើសំឡេង…';

  @override
  String get voiceStart => 'និយាយ';

  @override
  String get errorAudioTooLarge => 'ការថតវែងពេក។ សូមនិយាយក្រោមមួយនាទី។';

  @override
  String get errorAudioUnsupported => 'ទម្រង់សំឡេងនេះមិនត្រូវបានគាំទ្រទេ។';

  @override
  String get navHome => 'ទំព័រដើម';

  @override
  String get more => 'ច្រើនទៀត';

  @override
  String get recent => 'ថ្មីៗ';

  @override
  String get seeAll => 'មើលទាំងអស់';

  @override
  String get openAssistant => 'បើកជំនួយការ';

  @override
  String get wallets => 'កាបូប';

  @override
  String get wallet => 'កាបូប';

  @override
  String get newWallet => 'កាបូបថ្មី';

  @override
  String get walletName => 'ឈ្មោះកាបូប';

  @override
  String get openingBalance => 'សមតុល្យដំបូង';

  @override
  String get rename => 'ប្តូរឈ្មោះ';

  @override
  String get archive => 'ទុកក្នុងបណ្ណសារ';

  @override
  String get unarchive => 'ស្តារវិញ';

  @override
  String get archived => 'បានទុកក្នុងបណ្ណសារ';

  @override
  String get riel => 'រៀល';

  @override
  String get dollar => 'ដុល្លារ';

  @override
  String get nameRequired => 'សូមបញ្ចូលឈ្មោះ (មិនលើស ៤០ តួអក្សរ)';

  @override
  String get invalidOpeningBalance =>
      'សូមបញ្ចូលសូន្យ ឬច្រើនជាងនេះ។ ប្រាក់រៀលមិនមានទសភាគ ដុល្លារមានទសភាគមិនលើស ២ ខ្ទង់។';

  @override
  String get history => 'ប្រវត្តិ';

  @override
  String get noTransactions => 'មិនទាន់មានប្រតិបត្តិការទេ';

  @override
  String get deleteTransaction => 'លុបប្រតិបត្តិការនេះ?';

  @override
  String get delete => 'លុប';

  @override
  String get addTransaction => 'បន្ថែមប្រតិបត្តិការ';

  @override
  String get editTransaction => 'កែប្រតិបត្តិការ';

  @override
  String get date => 'កាលបរិច្ឆេទ';

  @override
  String get chooseCategory => 'ជ្រើសរើសប្រភេទ';

  @override
  String get newCategory => 'ប្រភេទថ្មី';

  @override
  String get nameKhmer => 'ឈ្មោះជាភាសាខ្មែរ';

  @override
  String get nameEnglish => 'ឈ្មោះជាភាសាអង់គ្លេស';

  @override
  String get invalidAmountKhr => 'ប្រាក់រៀលត្រូវតែជាចំនួនគត់ធំជាងសូន្យ';

  @override
  String get insights => 'ការវិភាគ';

  @override
  String get thisMonth => 'ខែនេះ';

  @override
  String get lastMonth => 'ខែមុន';

  @override
  String get byCategory => 'ការចំណាយតាមប្រភេទ ខែនេះ';

  @override
  String get noSpending => 'មិនទាន់មានការចំណាយទេ';

  @override
  String get compareTitle => 'ខែនេះ ធៀបនឹងខែមុន';

  @override
  String get scanReceipt => 'ស្កេនវិក្កយបត្រ';

  @override
  String get takePhoto => 'ថតរូប';

  @override
  String get chooseFromGallery => 'ជ្រើសពីវិចិត្រសាល';

  @override
  String get cameraPermissionTitle => 'ត្រូវការកាមេរ៉ា';

  @override
  String get cameraPermissionBody =>
      'LuyMate ត្រូវការកាមេរ៉ា ដើម្បីអានវិក្កយបត្ររបស់អ្នក។ អ្នកអាចអនុញ្ញាតនៅក្នុងការកំណត់ ឬបញ្ចូលប្រតិបត្តិការដោយដៃ។';

  @override
  String get keepReceiptTitle => 'រក្សារូបនេះទុកទេ?';

  @override
  String get keepReceiptBody =>
      'LuyMate អាចរក្សារូបវិក្កយបត្រទុករយៈពេល ៣០ ថ្ងៃ ដើម្បីឱ្យអ្នកមើលវាម្តងទៀតបាន។ រូបនឹងត្រូវលុបបន្ទាប់ពីនោះ ឬនៅពេលអ្នកលុបគណនីរបស់អ្នក។';

  @override
  String get keepReceiptYes => 'រក្សាទុក ៣០ ថ្ងៃ';

  @override
  String get keepReceiptNo => 'កុំរក្សាទុក';

  @override
  String get receiptTooLarge => 'រូបភាពធំពេក។ សូមសាកល្បងរូបផ្សេង។';

  @override
  String get savedOffline => 'បានរក្សាទុកលើទូរស័ព្ទ។ នឹងធ្វើសមកាលកម្មពេលមានអ៊ីនធឺណិតវិញ។';

  @override
  String get offlineCached => 'គ្មានអ៊ីនធឺណិត៖ បង្ហាញទិន្នន័យដែលបានរក្សាទុកចុងក្រោយ។';

  @override
  String pendingSync(String count) {
    return '$count កំពុងរង់ចាំធ្វើសមកាលកម្ម';
  }

  @override
  String syncConflict(String reason) {
    return 'មិនអាចធ្វើសមកាលកម្មបាន៖ $reason';
  }

  @override
  String get discard => 'បោះចោល';

  @override
  String get deleteAccountTitle => 'លុបគណនី និងទិន្នន័យរបស់ខ្ញុំ';

  @override
  String get deleteAccountBody =>
      'នេះនឹងលុបកាបូប ប្រតិបត្តិការ និងការកំណត់របស់អ្នកជាអចិន្ត្រៃយ៍ ពីម៉ាស៊ីនមេ និងទូរស័ព្ទនេះ។ មិនអាចត្រឡប់វិញបានទេ។';

  @override
  String get accountDeleted => 'គណនី និងទិន្នន័យរបស់អ្នកត្រូវបានលុបហើយ។';

  @override
  String get budgets => 'ថវិកា';

  @override
  String get newBudget => 'ថវិកាថ្មី';

  @override
  String get noBudgets => 'មិនទាន់មានថវិកាទេ';

  @override
  String get monthlyLimit => 'កំណត់ប្រចាំខែ';

  @override
  String get overBudget => 'លើសថវិកា';

  @override
  String get nearBudget => 'ជិតដល់កំណត់';

  @override
  String get withinBudget => 'នៅក្នុងថវិកា';

  @override
  String spentOfLimit(String spent, String limit) {
    return '$spent ក្នុងចំណោម $limit';
  }

  @override
  String remainingAmount(String amount) {
    return 'នៅសល់ $amount';
  }

  @override
  String overBy(String amount) {
    return 'លើស $amount';
  }

  @override
  String get goals => 'គោលដៅសន្សំ';

  @override
  String get newGoal => 'គោលដៅថ្មី';

  @override
  String get goalReached => 'អបអរសាទរ! អ្នកសន្សំបានគ្រប់ហើយ';

  @override
  String get noGoals => 'មិនទាន់មានគោលដៅសន្សំទេ';

  @override
  String get goalName => 'ឈ្មោះគោលដៅ';

  @override
  String get target => 'គោលដៅ';

  @override
  String get contribute => 'បន្ថែមការសន្សំ';

  @override
  String savedOfTarget(String saved, String target) {
    return 'សន្សំបាន $saved ក្នុងចំណោម $target';
  }

  @override
  String transferPreview(String amount, String from, String to) {
    return 'ផ្ទេរ $amount ពី $from ទៅ $to';
  }

  @override
  String willDelete(String item) {
    return 'លុប៖ $item';
  }

  @override
  String willChange(String before, String after) {
    return 'កែ៖ $before → $after';
  }

  @override
  String get draftDiscarded => 'បានបោះចោល។ មិនបានរក្សាទុកអ្វីទេ។';
}
