// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Tamil (`ta`).
class AppLocalizationsTa extends AppLocalizations {
  AppLocalizationsTa([String locale = 'ta']) : super(locale);

  @override
  String get appTitle => 'திருப்பூர் லைன் மேனேஜர்';

  @override
  String get login => 'உள்நுழை';

  @override
  String get username => 'பயனர் பெயர்';

  @override
  String get password => 'கடவுச்சொல்';

  @override
  String get logout => 'வெளியேறு';

  @override
  String get dashboard => 'டாஷ்போர்டு';

  @override
  String get styles => 'ஸ்டைல்கள்';

  @override
  String get style => 'வடிவம்';

  @override
  String get operations => 'பணிகள்';

  @override
  String get workers => 'தொழிலாளர்கள்';

  @override
  String get orders => 'ஆர்டர்கள்';

  @override
  String get submissions => 'சமர்ப்பிப்புகள்';

  @override
  String get approvals => 'ஒப்புதல்கள்';

  @override
  String get payments => 'கொடுப்பனவுகள்';

  @override
  String get reports => 'அறிக்கைகள்';

  @override
  String get settings => 'அமைப்புகள்';

  @override
  String get save => 'சேமி';

  @override
  String get cancel => 'ரத்து';

  @override
  String get add => 'சேர்';

  @override
  String get edit => 'திருத்து';

  @override
  String get delete => 'நீக்கு';

  @override
  String get name => 'பெயர்';

  @override
  String get status => 'நிலை';

  @override
  String get active => 'செயலில்';

  @override
  String get inactive => 'செயலற்ற';

  @override
  String get submit => 'சமர்ப்பி';

  @override
  String get approve => 'ஒப்புதல்';

  @override
  String get reject => 'நிராகரி';

  @override
  String get pending => 'நிலுவை';

  @override
  String get approved => 'ஒப்புதல் பெற்றது';

  @override
  String get rejected => 'நிராகரிக்கப்பட்டது';

  @override
  String get paid => 'செலுத்தப்பட்டது';

  @override
  String get unpaid => 'செலுத்தப்படவில்லை';

  @override
  String get quantity => 'அளவு';

  @override
  String get rate => 'விலை';

  @override
  String get amount => 'தொகை';

  @override
  String get date => 'தேதி';

  @override
  String get week => 'வாரம்';

  @override
  String get total => 'மொத்தம்';

  @override
  String get noData => 'தரவு இல்லை';

  @override
  String get requiredField => 'இந்த புலம் அவசியம்';

  @override
  String get invalidNumber => 'சரியான எண்ணை உள்ளிடவும்';

  @override
  String get theme => 'தீம்';

  @override
  String get language => 'மொழி';

  @override
  String get system => 'அமைப்பு';

  @override
  String get light => 'ஒளி';

  @override
  String get dark => 'இருள்';

  @override
  String get english => 'ஆங்கிலம்';

  @override
  String get tamil => 'தமிழ்';

  @override
  String get manager => 'மேலாளர்';

  @override
  String get worker => 'தொழிலாளர்';

  @override
  String get myWork => 'என் வேலை';

  @override
  String get myEarnings => 'என் வருமானம்';

  @override
  String get welcome => 'வரவேற்பு';

  @override
  String get home => 'முகப்பு';

  @override
  String get signIn => 'உள்நுழை';

  @override
  String get signInPrompt =>
      'உற்பத்தி, ஒப்புதல்கள் மற்றும் கொடுப்பனவுகளை நிர்வகிக்க உள்நுழையவும்.';

  @override
  String get defaultManagerLogin =>
      'இயல்புநிலை மேலாளர் உள்நுழைவு: manager / manager123';

  @override
  String get required => 'அவசியம்';

  @override
  String get selectStyle => 'ஸ்டைலைத் தேர்ந்தெடுக்கவும்';

  @override
  String get enterValidQuantity => 'சரியான அளவை உள்ளிடவும்';

  @override
  String get enterValidRate => 'சரியான விலையை உள்ளிடவும்';

  @override
  String get saving => 'சேமிக்கிறது...';

  @override
  String errorPrefix(Object value) {
    return 'பிழை: $value';
  }

  @override
  String couldNotSave(Object error) {
    return 'சேமிக்க முடியவில்லை: $error';
  }

  @override
  String get noDetails => 'விவரங்கள் இல்லை';

  @override
  String get open => 'திறந்தது';

  @override
  String get closed => 'மூடப்பட்டது';

  @override
  String get addWorker => 'தொழிலாளரைச் சேர்';

  @override
  String get editWorker => 'தொழிலாளரைத் திருத்து';

  @override
  String get workerName => 'தொழிலாளர் பெயர்';

  @override
  String get phoneOptional => 'தொலைபேசி (விருப்பம்)';

  @override
  String get skillOptional => 'திறன் / பிரிவு (விருப்பம்)';

  @override
  String get createLogin => 'தொழிலாளருக்கு உள்நுழைவு உருவாக்கு';

  @override
  String get createLoginHint => 'உற்பத்தியை சமர்ப்பிக்க தொழிலாளர் உள்நுழையலாம்';

  @override
  String get loginUsername => 'உள்நுழைவு பயனர் பெயர்';

  @override
  String get temporaryPassword => 'தற்காலிக கடவுச்சொல்';

  @override
  String minCharacters(Object count) {
    return 'குறைந்தது $count எழுத்துகள்';
  }

  @override
  String get noWorkers => 'தொழிலாளர்கள் இல்லை';

  @override
  String get noWorkersHint =>
      'தொழிலாளர்களைச் சேர்த்து, விருப்பத்தின்படி உள்நுழைவு உருவாக்கவும்.';

  @override
  String get garmentStyles => 'ஆடை ஸ்டைல்கள்';

  @override
  String get noStyles => 'ஸ்டைல்கள் இல்லை';

  @override
  String get noStylesHint => 'ஆர்டர்கள் உருவாக்க ஒரு ஆடை ஸ்டைலைச் சேர்க்கவும்.';

  @override
  String get addStyle => 'ஸ்டைல் சேர்';

  @override
  String get editStyle => 'ஸ்டைல் திருத்து';

  @override
  String get styleCode => 'ஸ்டைல் குறியீடு (உதா. ST-101)';

  @override
  String get styleName => 'ஸ்டைல் பெயர்';

  @override
  String get descriptionOptional => 'விளக்கம் (விருப்பம்)';

  @override
  String get noOperations => 'பணிகள் இல்லை';

  @override
  String get noOperationsHint =>
      'இயல்புநிலை விலையுடன் மீண்டும் பயன்படுத்தும் பணிகளைச் சேர்க்கவும்.';

  @override
  String get addOperation => 'பணி சேர்';

  @override
  String get editOperation => 'பணி திருத்து';

  @override
  String get operationName => 'பணி பெயர் (உதா. Sleeve attach)';

  @override
  String get defaultRate => 'ஒரு பீஸுக்கு இயல்புநிலை விலை';

  @override
  String get operationsAndRates => 'பணிகள் & விலைகள்';

  @override
  String get addOperationToStyle => 'ஸ்டைலுக்கு பணி சேர்';

  @override
  String get ratePerPiece => 'ஒரு பீஸுக்கு விலை';

  @override
  String get perPiece => '/ பீஸ்';

  @override
  String get noOperationsMapped => 'பணிகள் இணைக்கப்படவில்லை';

  @override
  String get noOperationsMappedHint =>
      'இந்த ஸ்டைலுக்கு தையல் பணிகளையும் அவற்றின் விலைகளையும் சேர்க்கவும்.';

  @override
  String get noOrders => 'ஆர்டர்கள் இல்லை';

  @override
  String get noOrdersHint =>
      'ஆர்டர் உருவாக்கி, பணிகளை தொழிலாளர்களுக்கு ஒதுக்கவும்.';

  @override
  String get createOrder => 'ஆர்டர் உருவாக்கு';

  @override
  String get newOrder => 'புதிய ஆர்டர்';

  @override
  String get orderNumber => 'ஆர்டர் எண்';

  @override
  String get customerName => 'வாடிக்கையாளர் பெயர்';

  @override
  String get garmentStyle => 'ஆடை ஸ்டைல்';

  @override
  String get orderQuantity => 'ஆர்டர் அளவு (பீஸ்கள்)';

  @override
  String get dueDateOptional => 'காலாவதி தேதி (விருப்பம்)';

  @override
  String get assignOperationToWorker => 'தொழிலாளருக்கு பணி ஒதுக்கு';

  @override
  String get assign => 'ஒதுக்கு';

  @override
  String get workerAssignments => 'தொழிலாளர் ஒதுக்கீடுகள்';

  @override
  String get noAssignments => 'ஒதுக்கீடுகள் இல்லை';

  @override
  String get noAssignmentsHint =>
      'மேலாளர் வேலை ஒதுக்கும்போது அது இங்கே தோன்றும்.';

  @override
  String get close => 'மூடு';

  @override
  String get reopen => 'மீண்டும் திற';

  @override
  String get orderNotFound => 'ஆர்டர் காணப்படவில்லை';

  @override
  String get submitProduction => 'உற்பத்தி சமர்ப்பி';

  @override
  String workDate(Object value) {
    return 'வேலை தேதி: $value';
  }

  @override
  String get completedPieces => 'முடிக்கப்பட்ட பீஸ்கள்';

  @override
  String get submitForApproval => 'ஒப்புதலுக்கு சமர்ப்பி';

  @override
  String get submissionSent => 'சமர்ப்பிப்பு ஒப்புதலுக்கு அனுப்பப்பட்டது.';

  @override
  String get workerView => 'தொழிலாளர் பார்வை';

  @override
  String get managerReviewHint =>
      'உற்பத்தி சமர்ப்பிக்க தொழிலாளராக உள்நுழையவும். மேலாளர்கள் ஒப்புதல்கள் பகுதியில் பரிசீலிக்கிறார்கள்.';

  @override
  String get noWorkerProfile => 'தொழிலாளர் சுயவிவரம் இணைக்கப்படவில்லை';

  @override
  String get linkWorkerHint =>
      'இந்த உள்நுழைவை தொழிலாளர் பதிவுடன் இணைக்க மேலாளரிடம் கேட்கவும்.';

  @override
  String get assignedWork => 'ஒதுக்கப்பட்ட வேலை';

  @override
  String get mySubmissions => 'என் சமர்ப்பிப்புகள்';

  @override
  String get noAssignmentsYet => 'ஒதுக்கீடுகள் இல்லை';

  @override
  String get noSubmissionsYet => 'சமர்ப்பிப்புகள் இல்லை.';

  @override
  String get reviewSubmission => 'சமர்ப்பிப்பை மதிப்பாய்வு';

  @override
  String submittedQty(Object value) {
    return 'சமர்ப்பித்த அளவு: $value';
  }

  @override
  String get approvedQuantity => 'அங்கீகரிக்கப்பட்ட அளவு';

  @override
  String get noteOptional => 'குறிப்பு (விருப்பம்)';

  @override
  String get rejectReasonHint => 'நிராகரிக்கும்போது காரணம் அவசியம்';

  @override
  String get rejectReasonRequired => 'நிராகரிப்பு காரணத்தை உள்ளிடவும்.';

  @override
  String get invalidApprovedQuantity =>
      'அங்கீகரிக்கப்பட்ட அளவு 0-ஐ விட அதிகமாகவும் சமர்ப்பித்த அளவை விட அதிகமாக இல்லாமலும் இருக்க வேண்டும்.';

  @override
  String get submissionApproved => 'சமர்ப்பிப்பு அங்கீகரிக்கப்பட்டது.';

  @override
  String get submissionRejected => 'சமர்ப்பிப்பு நிராகரிக்கப்பட்டது.';

  @override
  String get managerOnly => 'மேலாளர் அணுகல் மட்டும்';

  @override
  String get managerOnlyHint =>
      'மேலாளர்கள் மட்டுமே சமர்ப்பிப்புகளை மதிப்பாய்வு செய்யலாம்.';

  @override
  String get review => 'மதிப்பாய்வு';

  @override
  String reviewedBy(Object name) {
    return 'மதிப்பாய்வு செய்தவர்: $name';
  }

  @override
  String noteLabel(Object note) {
    return 'குறிப்பு: $note';
  }

  @override
  String get reviewHistory => 'மதிப்பாய்வு வரலாறு';

  @override
  String get noReviewHistory => 'மதிப்பாய்வு வரலாறு இல்லை.';

  @override
  String get requestCorrection => 'திருத்தம் கோரு';

  @override
  String get correctionReason => 'திருத்த காரணம்';

  @override
  String get correctionReasonRequired => 'திருத்த காரணத்தை உள்ளிடவும்.';

  @override
  String get reopenForReview => 'மீண்டும் மதிப்பாய்வுக்கு திற';

  @override
  String get submissionReopened =>
      'திருத்தத்திற்காக சமர்ப்பிப்பு மீண்டும் திறக்கப்பட்டது.';

  @override
  String get allDates => 'அனைத்து தேதிகள்';

  @override
  String get pickDate => 'தேதி தேர்வு';

  @override
  String get alreadyPaidWeek => 'இந்த வாரம் ஏற்கனவே பணம் செலுத்தப்பட்டது.';

  @override
  String get paymentMarkedPaid =>
      'கொடுப்பனவு செலுத்தப்பட்டதாகக் குறிக்கப்பட்டது.';

  @override
  String get markAsPaid => 'செலுத்தப்பட்டதாகக் குறி';

  @override
  String get markPaid => 'பணம் செலுத்து';

  @override
  String get recordAndPay => 'பதிவு செய்து செலுத்து';

  @override
  String get changeWeek => 'வாரம் மாற்று';

  @override
  String get earningsHint =>
      'வருமானம் அங்கீகரிக்கப்பட்ட பீஸ்கள் x பணி விலை உறுதிப்படுத்தலிலிருந்து கணக்கிடப்படுகிறது.';

  @override
  String get noApprovedEarnings =>
      'இந்த வாரம் அங்கீகரிக்கப்பட்ட வருமானம் இல்லை';

  @override
  String get noApprovedEarningsHint =>
      'வார ஊதிய பதிவுகளை உருவாக்க தொழிலாளர் சமர்ப்பிப்புகளை அங்கீகரிக்கவும்.';

  @override
  String get notRecorded => 'இதுவரை பதிவு செய்யப்படவில்லை';

  @override
  String recordStatus(Object status) {
    return 'பதிவு: $status';
  }

  @override
  String get earningsSummary => 'வருமான சுருக்கம்';

  @override
  String get approvedPieces => 'அங்கீகரிக்கப்பட்ட பீஸ்கள்';

  @override
  String get approvedEarnings => 'அங்கீகரிக்கப்பட்ட வருமானம்';

  @override
  String get paidAmount => 'செலுத்திய தொகை';

  @override
  String get balance => 'மீதம் (அங்கீகரித்தது - செலுத்தியது)';

  @override
  String get pendingPieces => 'நிலுவையிலுள்ள பீஸ்கள்';

  @override
  String get paymentHistory => 'கொடுப்பனவு வரலாறு';

  @override
  String get noPaymentRecords => 'கொடுப்பனவு பதிவுகள் இல்லை.';

  @override
  String get weekly => 'வாரம்';

  @override
  String get workerWise => 'தொழிலாளர் வாரியாக';

  @override
  String get operationReport => 'பணிகள்';

  @override
  String currentWeek(Object week) {
    return 'நடப்பு வாரம் ($week)';
  }

  @override
  String get noApprovedProduction =>
      'இந்த வாரம் அங்கீகரிக்கப்பட்ட உற்பத்தி இல்லை';

  @override
  String get noApprovedProductionHint =>
      'அங்கீகரிக்கப்பட்ட சமர்ப்பிப்புகள் இங்கே தோன்றும்.';

  @override
  String get noWorkerEarnings => 'தொழிலாளர் வருமானம் இல்லை';

  @override
  String get noWorkerEarningsHint =>
      'தொழிலாளர் வாரியான அறிக்கைகளைக் காண சமர்ப்பிப்புகளை அங்கீகரிக்கவும்.';

  @override
  String get noApprovedOperation => 'அங்கீகரிக்கப்பட்ட பணி தரவு இல்லை';

  @override
  String get noApprovedOperationHint =>
      'அங்கீகரிக்கப்பட்ட சமர்ப்பிப்புகள் பணி வாரியாக இங்கே காட்டப்படும்.';

  @override
  String get myReport => 'என் அறிக்கை';

  @override
  String get recentSubmissions => 'அண்மைய சமர்ப்பிப்புகள்';

  @override
  String get managerOverview => 'மேலாளர் கண்ணோட்டம்';

  @override
  String get yourWorkOverview => 'உங்கள் வேலை கண்ணோட்டம்';

  @override
  String couldNotLoadDashboard(Object error) {
    return 'டாஷ்போர்டு ஏற்ற முடியவில்லை: $error';
  }

  @override
  String get activeWorkers => 'செயலில் உள்ள தொழிலாளர்கள்';

  @override
  String get activeStyles => 'செயலில் உள்ள ஸ்டைல்கள்';

  @override
  String get openOrders => 'திறந்த ஆர்டர்கள்';

  @override
  String get pendingApprovals => 'நிலுவையிலுள்ள ஒப்புதல்கள்';

  @override
  String thisWeek(Object week) {
    return 'இந்த வாரம் ($week)';
  }

  @override
  String approvedPiecesAndAmount(Object amount, Object pieces) {
    return '$pieces அங்கீகரிக்கப்பட்ட பீஸ்கள் • $amount';
  }

  @override
  String get masterData => 'முதன்மை தரவு';

  @override
  String get garmentStylesTile => 'ஆடை ஸ்டைல்கள்';

  @override
  String get garmentStylesHint =>
      'ஸ்டைல்கள் உருவாக்கி பணிகள்/விலைகளை இணைக்கவும்';

  @override
  String get stitchingOperationsTile => 'தையல் பணிகள்';

  @override
  String get stitchingOperationsHint =>
      'இயல்புநிலை விலையுடன் மீண்டும் பயன்படுத்தும் பணிகள்';

  @override
  String get workersTile => 'தொழிலாளர்கள்';

  @override
  String get workersHint => 'தொழிலாளர் பதிவுகள் மற்றும் உள்நுழைவு அணுகல்';

  @override
  String get readyForToday => 'இன்று தயார்';

  @override
  String get workerHint =>
      'பீஸ்கள் சமர்ப்பிக்க \"என் வேலை\"யையும், ஒப்புதல்கள் மற்றும் கொடுப்பனவுகளைக் கண்காணிக்க \"வருமானம்\"யையும் பயன்படுத்தவும்.';

  @override
  String get changePassword => 'கடவுச்சொல் மாற்று';

  @override
  String get currentPassword => 'தற்போதைய கடவுச்சொல்';

  @override
  String get newPassword => 'புதிய கடவுச்சொல்';

  @override
  String get confirmPassword => 'கடவுச்சொல்லை உறுதிப்படுத்து';

  @override
  String get passwordsDoNotMatch => 'கடவுச்சொற்கள் பொருந்தவில்லை.';

  @override
  String get passwordChanged => 'கடவுச்சொல் மாற்றப்பட்டது.';

  @override
  String get resetWorkerPassword => 'தொழிலாளர் கடவுச்சொல்லை மீண்டும் அமை';

  @override
  String get loginAccess => 'உள்நுழைவு அணுகல்';

  @override
  String get activateLogin => 'உள்நுழைவை செயல்படுத்து';

  @override
  String get deactivateLogin => 'உள்நுழைவை செயல்நிறுத்து';

  @override
  String get admin => 'நிர்வாகம்';

  @override
  String qty(Object value) {
    return 'அளவு $value';
  }

  @override
  String approvedQty(Object value) {
    return 'அங்கீகரித்தது $value';
  }

  @override
  String piecesCount(Object count) {
    return '$count பீஸ்கள்';
  }

  @override
  String weeksCount(Object count) {
    return '$count வாரம்(கள்)';
  }

  @override
  String get rateSnapshot => 'விலை உறுதிப்படுத்தல்';

  @override
  String get invalidLogin => 'பயனர் பெயர் அல்லது கடவுச்சொல் தவறானது.';

  @override
  String resetPasswordFor(Object name) {
    return '$nameக்கான கடவுச்சொல்லை மீண்டும் அமை';
  }

  @override
  String get loginDisabled => 'உள்நுழைவு முடக்கப்பட்டது';

  @override
  String get loginEnabled => 'உள்நுழைவு இயக்கப்பட்டது';

  @override
  String get saved => 'சேமிக்கப்பட்டது.';

  @override
  String get workerLoginMissing =>
      'இந்த தொழிலாளருக்கு உள்நுழைவு இணைக்கப்படவில்லை.';

  @override
  String noStatusSubmissions(Object status) {
    return '$status சமர்ப்பிப்புகள் இல்லை';
  }

  @override
  String get styleWise => 'ஸ்டைல் வாரியாக';

  @override
  String get noStyleProduction => 'ஸ்டைல் வாரியான உற்பத்தி தரவு இல்லை';

  @override
  String get noStyleProductionHint =>
      'சமர்ப்பிப்புகள் ஸ்டைல், ஆர்டர், பணி மற்றும் தொழிலாளர் வாரியாக இங்கே காட்டப்படும்.';

  @override
  String completedApproved(Object approved, Object completed) {
    return 'முடிக்கப்பட்டது $completed • அங்கீகரிக்கப்பட்டது $approved';
  }

  @override
  String get loadError => 'தரவை ஏற்ற முடியவில்லை';

  @override
  String get retry => 'மீண்டும் முயற்சி';

  @override
  String get operation => 'பணி';

  @override
  String get createOperationFirst => 'முதலில் ஒரு பணியை உருவாக்கவும்.';

  @override
  String get addWorkersFirst =>
      'முதலில் செயலில் உள்ள தொழிலாளர்களைச் சேர்க்கவும்.';

  @override
  String get mapOperationsFirst => 'முதலில் இந்த ஸ்டைலுக்கு பணிகளை இணைக்கவும்.';

  @override
  String assignmentsCount(Object count) {
    return '$count ஒதுக்கீடுகள்';
  }

  @override
  String dueDate(Object value) {
    return 'காலாவதி: $value';
  }

  @override
  String get order => 'ஆர்டர்';

  @override
  String styleLabel(Object value) {
    return 'ஸ்டைல்: $value';
  }

  @override
  String markPaidConfirm(Object amount, Object week, Object worker) {
    return '$week வாரத்தை $workerக்காக செலுத்தப்பட்டதாகக் குறிக்கவா?\n\nதொகை: $amount\n\nஇந்த நடவடிக்கை கொடுப்பனவைப் பதிவு செய்து, அதே அங்கீகரிக்கப்பட்ட சமர்ப்பிப்புகளுக்கு மீண்டும் பணம் செலுத்துவதைத் தடுக்கிறது.';
  }

  @override
  String couldNotMarkPaid(Object error) {
    return 'செலுத்தப்பட்டதாகக் குறிக்க முடியவில்லை: $error';
  }

  @override
  String approvedPiecesWeeks(Object pieces, Object weeks) {
    return '$pieces அங்கீகரிக்கப்பட்ட பீஸ்கள், $weeks வாரம்(கள்)';
  }

  @override
  String paidLabel(Object value) {
    return 'செலுத்தியது: $value';
  }

  @override
  String balanceLabel(Object value) {
    return 'மீதம்: $value';
  }

  @override
  String get removeAssignmentConfirm => 'இந்த ஒதுக்கீட்டை நீக்கவா?';

  @override
  String get removeOperationMappingConfirm =>
      'இந்த பணியை ஸ்டைலிலிருந்து நீக்கவா?';

  @override
  String get allWeeks => 'அனைத்து வாரங்கள்';

  @override
  String get allWorkers => 'அனைத்து தொழிலாளர்கள்';

  @override
  String get allStyles => 'அனைத்து ஸ்டைல்கள்';

  @override
  String get allOperations => 'அனைத்து பணிகள்';

  @override
  String weekLabel(Object value) {
    return 'வாரம்: $value';
  }

  @override
  String get search => 'தேடு';

  @override
  String get searchWorkers => 'பெயர், தொலைபேசி அல்லது திறனைத் தேடு';

  @override
  String get searchOperations => 'பணி பெயரைத் தேடு';

  @override
  String get searchStyles => 'ஸ்டைலைத் தேடு';

  @override
  String get noMatches => 'பொருந்தும் பதிவுகள் இல்லை';

  @override
  String get all => 'அனைத்தும்';

  @override
  String get duplicateWorker => 'இந்த பெயருடன் தொழிலாளர் ஏற்கனவே உள்ளார்.';

  @override
  String get invalidWorkerName => 'சரியான தொழிலாளர் பெயரை உள்ளிடவும்';

  @override
  String get invalidPhone => 'சரியான தொலைபேசி எண்ணை உள்ளிடவும்';

  @override
  String get duplicateOperation => 'இந்த பெயருடன் பணி ஏற்கனவே உள்ளது.';

  @override
  String get invalidOperationName => 'சரியான பணி பெயரை உள்ளிடவும்';

  @override
  String get operationExamples =>
      'உதா: தோள்பட்டை இணைப்பு, கழுத்து ரிப் இணைப்பு, கைக்குழி தையல், அடிப்புற ஹெம்மிங், பக்க தையல்';

  @override
  String get operationInUse =>
      'இந்த பணி ஏற்கனவே உள்ள உற்பத்தி பதிவுகளில் பயன்படுத்தப்பட்டுள்ளதால் மாற்றவும் நீக்கவும் முடியாது.';

  @override
  String get mappingInUse =>
      'இந்த விலை ஏற்கனவே உள்ள ஒதுக்கீடுகளுடன் இணைக்கப்பட்டுள்ளதால் நீக்க முடியாது.';

  @override
  String get deactivateWorker => 'தொழிலாளரை செயலற்றதாக்கு';

  @override
  String get activateWorker => 'தொழிலாளரை செயல்படுத்து';

  @override
  String get deactivateOperation => 'பணியை செயலற்றதாக்கு';

  @override
  String get activateOperation => 'பணியை செயல்படுத்து';

  @override
  String deactivateWorkerConfirm(Object name) {
    return '$nameயை செயலற்றதாக்கவா? கடந்த உற்பத்தி, வருமானம் மற்றும் கொடுப்பனவுகள் பாதுகாப்பாக இருக்கும்.';
  }

  @override
  String deactivateOperationConfirm(Object name) {
    return '$nameயை செயலற்றதாக்கவா? ஏற்கனவே உள்ள ஒதுக்கீடுகளும் விலைகளும் பாதுகாப்பாக இருக்கும்.';
  }

  @override
  String get editRate => 'விலையைத் திருத்து';

  @override
  String get invalidUsername =>
      'பயனர் பெயர் குறைந்தது 3 எழுத்துகளாக இருக்க வேண்டும்.';

  @override
  String get searchOrders => 'ஆர்டர் எண் அல்லது வாடிக்கையாளரைத் தேடு';

  @override
  String get dueFrom => 'தேதி முதல்';

  @override
  String get dueTo => 'தேதி வரை';

  @override
  String get filters => 'வடிகட்டிகள்';

  @override
  String get clear => 'நீக்கு';

  @override
  String get applyFilters => 'வடிகட்டிகளை பயன்படுத்து';

  @override
  String get clearFilters => 'வடிகட்டிகளை நீக்கு';

  @override
  String get editOrder => 'ஆர்டரைத் திருத்து';

  @override
  String get orderStatus => 'ஆர்டர் நிலை';

  @override
  String get orderHistoryLocked =>
      'இந்த ஆர்டரில் உற்பத்தி பதிவுகள் உள்ளன. ஆர்டர் எண், ஸ்டைல் மற்றும் அளவு மாற்ற முடியாது.';

  @override
  String closeOrderConfirm(Object orderNo) {
    return '$orderNoயை மூடவா? புதிய ஒதுக்கீடுகளும் உற்பத்தி பதிவுகளும் தடுக்கப்படும். பழைய பதிவுகள் பாதுகாப்பாக இருக்கும்.';
  }

  @override
  String reopenOrderConfirm(Object orderNo) {
    return '$orderNoயை மீண்டும் திறக்கவா?';
  }

  @override
  String get productionProgress => 'உற்பத்தி முன்னேற்றம்';

  @override
  String get assignedPieces => 'ஒதுக்கப்பட்ட துண்டுகள்';

  @override
  String get submittedPieces => 'சமர்ப்பித்த துண்டுகள்';

  @override
  String get operationProgress => 'பணி வாரியான முன்னேற்றம்';

  @override
  String get workerProgress => 'தொழிலாளர் வாரியான முன்னேற்றம்';

  @override
  String get assignedOperations => 'ஒதுக்கப்பட்ட பணிகள்';

  @override
  String get sharedOperations => 'பகிரப்பட்ட பணிகள்';

  @override
  String get currentRate => 'தற்போதைய விலை';

  @override
  String get rateSnapshotHint =>
      'இந்த விலை ஒதுக்கீட்டுடன் சேமிக்கப்படும். பிறகு விலை மாற்றினால் இது மாறாது.';

  @override
  String get deactivateAssignment => 'ஒதுக்கீட்டை செயலற்றதாக்கு';

  @override
  String get activateAssignment => 'ஒதுக்கீட்டை செயல்படுத்து';

  @override
  String get deactivateAssignmentConfirm =>
      'இந்த ஒதுக்கீட்டை செயலற்றதாக்கவா? கடந்த உற்பத்தி மற்றும் வருமானம் பாதுகாப்பாக இருக்கும்.';

  @override
  String get allOperationsAssigned =>
      'அனைத்து பணிகளும் இந்த தொழிலாளருக்கு ஏற்கனவே ஒதுக்கப்பட்டுள்ளன.';

  @override
  String get quantityExceeded =>
      'இந்த பணிக்கு ஆர்டர் அளவை விட அதிகமாக உள்ளிட முடியாது.';

  @override
  String get invalidOrderNumber => 'சரியான ஆர்டர் எண்ணை உள்ளிடவும்';

  @override
  String get duplicateOrder => 'இந்த ஆர்டர் எண் ஏற்கனவே உள்ளது.';

  @override
  String get orderHistoryError =>
      'உற்பத்தி பதிவுகள் உள்ள ஆர்டரில் ஆர்டர் எண், ஸ்டைல் அல்லது அளவை மாற்ற முடியாது.';

  @override
  String get orderClosedAssign =>
      'இந்த ஆர்டர் மூடப்பட்டுள்ளது. பணி ஒதுக்க மீண்டும் திறக்கவும்.';

  @override
  String get assignmentInactive => 'இந்த ஒதுக்கீடு செயலற்றது.';
}
