import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ta.dart';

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
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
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
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ta'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Tiruppur Line Manager'**
  String get appTitle;

  /// No description provided for @login.
  ///
  /// In en, this message translates to:
  /// **'Login'**
  String get login;

  /// No description provided for @username.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get username;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Logout'**
  String get logout;

  /// No description provided for @dashboard.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get dashboard;

  /// No description provided for @styles.
  ///
  /// In en, this message translates to:
  /// **'Styles'**
  String get styles;

  /// No description provided for @style.
  ///
  /// In en, this message translates to:
  /// **'Style'**
  String get style;

  /// No description provided for @operations.
  ///
  /// In en, this message translates to:
  /// **'Operations'**
  String get operations;

  /// No description provided for @workers.
  ///
  /// In en, this message translates to:
  /// **'Workers'**
  String get workers;

  /// No description provided for @orders.
  ///
  /// In en, this message translates to:
  /// **'Orders'**
  String get orders;

  /// No description provided for @submissions.
  ///
  /// In en, this message translates to:
  /// **'Submissions'**
  String get submissions;

  /// No description provided for @approvals.
  ///
  /// In en, this message translates to:
  /// **'Approvals'**
  String get approvals;

  /// No description provided for @payments.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get payments;

  /// No description provided for @reports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get reports;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name;

  /// No description provided for @status.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get status;

  /// No description provided for @active.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get active;

  /// No description provided for @inactive.
  ///
  /// In en, this message translates to:
  /// **'Inactive'**
  String get inactive;

  /// No description provided for @submit.
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get submit;

  /// No description provided for @approve.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get approve;

  /// No description provided for @reject.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get reject;

  /// No description provided for @pending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get pending;

  /// No description provided for @approved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get approved;

  /// No description provided for @rejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get rejected;

  /// No description provided for @paid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get paid;

  /// No description provided for @unpaid.
  ///
  /// In en, this message translates to:
  /// **'Unpaid'**
  String get unpaid;

  /// No description provided for @quantity.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get quantity;

  /// No description provided for @rate.
  ///
  /// In en, this message translates to:
  /// **'Rate'**
  String get rate;

  /// No description provided for @amount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get amount;

  /// No description provided for @date.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get date;

  /// No description provided for @week.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get week;

  /// No description provided for @total.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get total;

  /// No description provided for @noData.
  ///
  /// In en, this message translates to:
  /// **'No data yet'**
  String get noData;

  /// No description provided for @requiredField.
  ///
  /// In en, this message translates to:
  /// **'This field is required'**
  String get requiredField;

  /// No description provided for @invalidNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid number'**
  String get invalidNumber;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @system.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get system;

  /// No description provided for @light.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get light;

  /// No description provided for @dark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get dark;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @tamil.
  ///
  /// In en, this message translates to:
  /// **'Tamil'**
  String get tamil;

  /// No description provided for @manager.
  ///
  /// In en, this message translates to:
  /// **'Manager'**
  String get manager;

  /// No description provided for @worker.
  ///
  /// In en, this message translates to:
  /// **'Worker'**
  String get worker;

  /// No description provided for @myWork.
  ///
  /// In en, this message translates to:
  /// **'My Work'**
  String get myWork;

  /// No description provided for @myEarnings.
  ///
  /// In en, this message translates to:
  /// **'My Earnings'**
  String get myEarnings;

  /// No description provided for @welcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome'**
  String get welcome;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @signInPrompt.
  ///
  /// In en, this message translates to:
  /// **'Sign in to manage production, approvals and earnings.'**
  String get signInPrompt;

  /// No description provided for @defaultManagerLogin.
  ///
  /// In en, this message translates to:
  /// **'Default manager login: manager / manager123'**
  String get defaultManagerLogin;

  /// No description provided for @required.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get required;

  /// No description provided for @selectStyle.
  ///
  /// In en, this message translates to:
  /// **'Select a style'**
  String get selectStyle;

  /// No description provided for @enterValidQuantity.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid quantity'**
  String get enterValidQuantity;

  /// No description provided for @enterValidRate.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid rate'**
  String get enterValidRate;

  /// No description provided for @saving.
  ///
  /// In en, this message translates to:
  /// **'Saving...'**
  String get saving;

  /// No description provided for @errorPrefix.
  ///
  /// In en, this message translates to:
  /// **'Error: {value}'**
  String errorPrefix(Object value);

  /// No description provided for @couldNotSave.
  ///
  /// In en, this message translates to:
  /// **'Could not save: {error}'**
  String couldNotSave(Object error);

  /// No description provided for @noDetails.
  ///
  /// In en, this message translates to:
  /// **'No details'**
  String get noDetails;

  /// No description provided for @open.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get open;

  /// No description provided for @closed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get closed;

  /// No description provided for @addWorker.
  ///
  /// In en, this message translates to:
  /// **'Add worker'**
  String get addWorker;

  /// No description provided for @editWorker.
  ///
  /// In en, this message translates to:
  /// **'Edit worker'**
  String get editWorker;

  /// No description provided for @workerName.
  ///
  /// In en, this message translates to:
  /// **'Worker name'**
  String get workerName;

  /// No description provided for @phoneOptional.
  ///
  /// In en, this message translates to:
  /// **'Phone (optional)'**
  String get phoneOptional;

  /// No description provided for @skillOptional.
  ///
  /// In en, this message translates to:
  /// **'Skill / section (optional)'**
  String get skillOptional;

  /// No description provided for @createLogin.
  ///
  /// In en, this message translates to:
  /// **'Create login for worker'**
  String get createLogin;

  /// No description provided for @createLoginHint.
  ///
  /// In en, this message translates to:
  /// **'Worker can sign in to submit production'**
  String get createLoginHint;

  /// No description provided for @loginUsername.
  ///
  /// In en, this message translates to:
  /// **'Login username'**
  String get loginUsername;

  /// No description provided for @temporaryPassword.
  ///
  /// In en, this message translates to:
  /// **'Temporary password'**
  String get temporaryPassword;

  /// No description provided for @minCharacters.
  ///
  /// In en, this message translates to:
  /// **'Min {count} characters'**
  String minCharacters(Object count);

  /// No description provided for @noWorkers.
  ///
  /// In en, this message translates to:
  /// **'No workers yet'**
  String get noWorkers;

  /// No description provided for @noWorkersHint.
  ///
  /// In en, this message translates to:
  /// **'Add workers and optionally create their login.'**
  String get noWorkersHint;

  /// No description provided for @garmentStyles.
  ///
  /// In en, this message translates to:
  /// **'Garment Styles'**
  String get garmentStyles;

  /// No description provided for @noStyles.
  ///
  /// In en, this message translates to:
  /// **'No styles yet'**
  String get noStyles;

  /// No description provided for @noStylesHint.
  ///
  /// In en, this message translates to:
  /// **'Add a garment style to start creating orders.'**
  String get noStylesHint;

  /// No description provided for @addStyle.
  ///
  /// In en, this message translates to:
  /// **'Add style'**
  String get addStyle;

  /// No description provided for @editStyle.
  ///
  /// In en, this message translates to:
  /// **'Edit style'**
  String get editStyle;

  /// No description provided for @styleCode.
  ///
  /// In en, this message translates to:
  /// **'Style code (e.g. ST-101)'**
  String get styleCode;

  /// No description provided for @styleName.
  ///
  /// In en, this message translates to:
  /// **'Style name'**
  String get styleName;

  /// No description provided for @descriptionOptional.
  ///
  /// In en, this message translates to:
  /// **'Description (optional)'**
  String get descriptionOptional;

  /// No description provided for @noOperations.
  ///
  /// In en, this message translates to:
  /// **'No operations yet'**
  String get noOperations;

  /// No description provided for @noOperationsHint.
  ///
  /// In en, this message translates to:
  /// **'Add reusable stitching operations with default rates.'**
  String get noOperationsHint;

  /// No description provided for @addOperation.
  ///
  /// In en, this message translates to:
  /// **'Add operation'**
  String get addOperation;

  /// No description provided for @editOperation.
  ///
  /// In en, this message translates to:
  /// **'Edit operation'**
  String get editOperation;

  /// No description provided for @operationName.
  ///
  /// In en, this message translates to:
  /// **'Operation name (e.g. Sleeve attach)'**
  String get operationName;

  /// No description provided for @defaultRate.
  ///
  /// In en, this message translates to:
  /// **'Default rate per piece'**
  String get defaultRate;

  /// No description provided for @operationsAndRates.
  ///
  /// In en, this message translates to:
  /// **'Operations & rates'**
  String get operationsAndRates;

  /// No description provided for @addOperationToStyle.
  ///
  /// In en, this message translates to:
  /// **'Add operation to style'**
  String get addOperationToStyle;

  /// No description provided for @ratePerPiece.
  ///
  /// In en, this message translates to:
  /// **'Rate per piece'**
  String get ratePerPiece;

  /// No description provided for @perPiece.
  ///
  /// In en, this message translates to:
  /// **'/ piece'**
  String get perPiece;

  /// No description provided for @noOperationsMapped.
  ///
  /// In en, this message translates to:
  /// **'No operations mapped'**
  String get noOperationsMapped;

  /// No description provided for @noOperationsMappedHint.
  ///
  /// In en, this message translates to:
  /// **'Add stitching operations and their piece rates for this style.'**
  String get noOperationsMappedHint;

  /// No description provided for @noOrders.
  ///
  /// In en, this message translates to:
  /// **'No orders yet'**
  String get noOrders;

  /// No description provided for @noOrdersHint.
  ///
  /// In en, this message translates to:
  /// **'Create an order, then assign operations to workers.'**
  String get noOrdersHint;

  /// No description provided for @createOrder.
  ///
  /// In en, this message translates to:
  /// **'Create order'**
  String get createOrder;

  /// No description provided for @newOrder.
  ///
  /// In en, this message translates to:
  /// **'New order'**
  String get newOrder;

  /// No description provided for @orderNumber.
  ///
  /// In en, this message translates to:
  /// **'Order number'**
  String get orderNumber;

  /// No description provided for @customerName.
  ///
  /// In en, this message translates to:
  /// **'Customer name'**
  String get customerName;

  /// No description provided for @garmentStyle.
  ///
  /// In en, this message translates to:
  /// **'Garment style'**
  String get garmentStyle;

  /// No description provided for @orderQuantity.
  ///
  /// In en, this message translates to:
  /// **'Order quantity (pieces)'**
  String get orderQuantity;

  /// No description provided for @dueDateOptional.
  ///
  /// In en, this message translates to:
  /// **'Due date (optional)'**
  String get dueDateOptional;

  /// No description provided for @assignOperationToWorker.
  ///
  /// In en, this message translates to:
  /// **'Assign operation to worker'**
  String get assignOperationToWorker;

  /// No description provided for @assign.
  ///
  /// In en, this message translates to:
  /// **'Assign'**
  String get assign;

  /// No description provided for @workerAssignments.
  ///
  /// In en, this message translates to:
  /// **'Worker assignments'**
  String get workerAssignments;

  /// No description provided for @noAssignments.
  ///
  /// In en, this message translates to:
  /// **'No assignments'**
  String get noAssignments;

  /// No description provided for @noAssignmentsHint.
  ///
  /// In en, this message translates to:
  /// **'When a manager assigns work to you, it will appear here.'**
  String get noAssignmentsHint;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @reopen.
  ///
  /// In en, this message translates to:
  /// **'Reopen'**
  String get reopen;

  /// No description provided for @orderNotFound.
  ///
  /// In en, this message translates to:
  /// **'Order not found'**
  String get orderNotFound;

  /// No description provided for @submitProduction.
  ///
  /// In en, this message translates to:
  /// **'Submit production'**
  String get submitProduction;

  /// No description provided for @workDate.
  ///
  /// In en, this message translates to:
  /// **'Work date: {value}'**
  String workDate(Object value);

  /// No description provided for @completedPieces.
  ///
  /// In en, this message translates to:
  /// **'Completed pieces'**
  String get completedPieces;

  /// No description provided for @submitForApproval.
  ///
  /// In en, this message translates to:
  /// **'Submit for approval'**
  String get submitForApproval;

  /// No description provided for @submissionSent.
  ///
  /// In en, this message translates to:
  /// **'Submission sent for approval.'**
  String get submissionSent;

  /// No description provided for @workerView.
  ///
  /// In en, this message translates to:
  /// **'Worker view'**
  String get workerView;

  /// No description provided for @managerReviewHint.
  ///
  /// In en, this message translates to:
  /// **'Sign in as a worker to submit production. Managers review in Approvals.'**
  String get managerReviewHint;

  /// No description provided for @noWorkerProfile.
  ///
  /// In en, this message translates to:
  /// **'No worker profile linked'**
  String get noWorkerProfile;

  /// No description provided for @linkWorkerHint.
  ///
  /// In en, this message translates to:
  /// **'Ask the manager to link this login to a worker record.'**
  String get linkWorkerHint;

  /// No description provided for @assignedWork.
  ///
  /// In en, this message translates to:
  /// **'Assigned work'**
  String get assignedWork;

  /// No description provided for @mySubmissions.
  ///
  /// In en, this message translates to:
  /// **'My submissions'**
  String get mySubmissions;

  /// No description provided for @noAssignmentsYet.
  ///
  /// In en, this message translates to:
  /// **'No assignments yet'**
  String get noAssignmentsYet;

  /// No description provided for @noSubmissionsYet.
  ///
  /// In en, this message translates to:
  /// **'No submissions yet.'**
  String get noSubmissionsYet;

  /// No description provided for @reviewSubmission.
  ///
  /// In en, this message translates to:
  /// **'Review submission'**
  String get reviewSubmission;

  /// No description provided for @submittedQty.
  ///
  /// In en, this message translates to:
  /// **'Submitted qty: {value}'**
  String submittedQty(Object value);

  /// No description provided for @approvedQuantity.
  ///
  /// In en, this message translates to:
  /// **'Approved quantity'**
  String get approvedQuantity;

  /// No description provided for @noteOptional.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get noteOptional;

  /// No description provided for @rejectReasonHint.
  ///
  /// In en, this message translates to:
  /// **'Reason required when rejecting'**
  String get rejectReasonHint;

  /// No description provided for @rejectReasonRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter a rejection reason.'**
  String get rejectReasonRequired;

  /// No description provided for @invalidApprovedQuantity.
  ///
  /// In en, this message translates to:
  /// **'Approved quantity must be greater than 0 and not more than submitted quantity.'**
  String get invalidApprovedQuantity;

  /// No description provided for @submissionApproved.
  ///
  /// In en, this message translates to:
  /// **'Submission approved.'**
  String get submissionApproved;

  /// No description provided for @submissionRejected.
  ///
  /// In en, this message translates to:
  /// **'Submission rejected.'**
  String get submissionRejected;

  /// No description provided for @managerOnly.
  ///
  /// In en, this message translates to:
  /// **'Manager access only'**
  String get managerOnly;

  /// No description provided for @managerOnlyHint.
  ///
  /// In en, this message translates to:
  /// **'Only managers can review submissions.'**
  String get managerOnlyHint;

  /// No description provided for @review.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get review;

  /// No description provided for @reviewedBy.
  ///
  /// In en, this message translates to:
  /// **'Reviewed by: {name}'**
  String reviewedBy(Object name);

  /// No description provided for @noteLabel.
  ///
  /// In en, this message translates to:
  /// **'Note: {note}'**
  String noteLabel(Object note);

  /// No description provided for @reviewHistory.
  ///
  /// In en, this message translates to:
  /// **'Review history'**
  String get reviewHistory;

  /// No description provided for @noReviewHistory.
  ///
  /// In en, this message translates to:
  /// **'No review history yet.'**
  String get noReviewHistory;

  /// No description provided for @requestCorrection.
  ///
  /// In en, this message translates to:
  /// **'Request correction'**
  String get requestCorrection;

  /// No description provided for @correctionReason.
  ///
  /// In en, this message translates to:
  /// **'Correction reason'**
  String get correctionReason;

  /// No description provided for @correctionReasonRequired.
  ///
  /// In en, this message translates to:
  /// **'Please enter a correction reason.'**
  String get correctionReasonRequired;

  /// No description provided for @reopenForReview.
  ///
  /// In en, this message translates to:
  /// **'Reopen for review'**
  String get reopenForReview;

  /// No description provided for @submissionReopened.
  ///
  /// In en, this message translates to:
  /// **'Submission reopened for correction.'**
  String get submissionReopened;

  /// No description provided for @allDates.
  ///
  /// In en, this message translates to:
  /// **'All dates'**
  String get allDates;

  /// No description provided for @pickDate.
  ///
  /// In en, this message translates to:
  /// **'Pick date'**
  String get pickDate;

  /// No description provided for @alreadyPaidWeek.
  ///
  /// In en, this message translates to:
  /// **'This week is already marked as paid.'**
  String get alreadyPaidWeek;

  /// No description provided for @paymentMarkedPaid.
  ///
  /// In en, this message translates to:
  /// **'Payment marked as paid.'**
  String get paymentMarkedPaid;

  /// No description provided for @markAsPaid.
  ///
  /// In en, this message translates to:
  /// **'Mark as paid'**
  String get markAsPaid;

  /// No description provided for @markPaid.
  ///
  /// In en, this message translates to:
  /// **'Mark paid'**
  String get markPaid;

  /// No description provided for @recordAndPay.
  ///
  /// In en, this message translates to:
  /// **'Record & Pay'**
  String get recordAndPay;

  /// No description provided for @changeWeek.
  ///
  /// In en, this message translates to:
  /// **'Change week'**
  String get changeWeek;

  /// No description provided for @earningsHint.
  ///
  /// In en, this message translates to:
  /// **'Earnings are calculated from approved pieces x operation rate snapshot.'**
  String get earningsHint;

  /// No description provided for @noApprovedEarnings.
  ///
  /// In en, this message translates to:
  /// **'No approved earnings for this week'**
  String get noApprovedEarnings;

  /// No description provided for @noApprovedEarningsHint.
  ///
  /// In en, this message translates to:
  /// **'Approve worker submissions to generate weekly salary records.'**
  String get noApprovedEarningsHint;

  /// No description provided for @notRecorded.
  ///
  /// In en, this message translates to:
  /// **'Not recorded yet'**
  String get notRecorded;

  /// No description provided for @recordStatus.
  ///
  /// In en, this message translates to:
  /// **'Record: {status}'**
  String recordStatus(Object status);

  /// No description provided for @earningsSummary.
  ///
  /// In en, this message translates to:
  /// **'Earnings summary'**
  String get earningsSummary;

  /// No description provided for @approvedPieces.
  ///
  /// In en, this message translates to:
  /// **'Approved pieces'**
  String get approvedPieces;

  /// No description provided for @approvedEarnings.
  ///
  /// In en, this message translates to:
  /// **'Approved earnings'**
  String get approvedEarnings;

  /// No description provided for @paidAmount.
  ///
  /// In en, this message translates to:
  /// **'Paid amount'**
  String get paidAmount;

  /// No description provided for @balance.
  ///
  /// In en, this message translates to:
  /// **'Balance (approved - paid)'**
  String get balance;

  /// No description provided for @pendingPieces.
  ///
  /// In en, this message translates to:
  /// **'Pending pieces'**
  String get pendingPieces;

  /// No description provided for @paymentHistory.
  ///
  /// In en, this message translates to:
  /// **'Payment history'**
  String get paymentHistory;

  /// No description provided for @noPaymentRecords.
  ///
  /// In en, this message translates to:
  /// **'No payment records yet.'**
  String get noPaymentRecords;

  /// No description provided for @weekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get weekly;

  /// No description provided for @workerWise.
  ///
  /// In en, this message translates to:
  /// **'Worker-wise'**
  String get workerWise;

  /// No description provided for @operationReport.
  ///
  /// In en, this message translates to:
  /// **'Operations'**
  String get operationReport;

  /// No description provided for @currentWeek.
  ///
  /// In en, this message translates to:
  /// **'Current week ({week})'**
  String currentWeek(Object week);

  /// No description provided for @noApprovedProduction.
  ///
  /// In en, this message translates to:
  /// **'No approved production this week'**
  String get noApprovedProduction;

  /// No description provided for @noApprovedProductionHint.
  ///
  /// In en, this message translates to:
  /// **'Approved submissions will appear here.'**
  String get noApprovedProductionHint;

  /// No description provided for @noWorkerEarnings.
  ///
  /// In en, this message translates to:
  /// **'No worker earnings yet'**
  String get noWorkerEarnings;

  /// No description provided for @noWorkerEarningsHint.
  ///
  /// In en, this message translates to:
  /// **'Approve submissions to see worker-wise reports.'**
  String get noWorkerEarningsHint;

  /// No description provided for @noApprovedOperation.
  ///
  /// In en, this message translates to:
  /// **'No approved operation data'**
  String get noApprovedOperation;

  /// No description provided for @noApprovedOperationHint.
  ///
  /// In en, this message translates to:
  /// **'Approved submissions will be grouped by operation here.'**
  String get noApprovedOperationHint;

  /// No description provided for @myReport.
  ///
  /// In en, this message translates to:
  /// **'My report'**
  String get myReport;

  /// No description provided for @recentSubmissions.
  ///
  /// In en, this message translates to:
  /// **'Recent submissions'**
  String get recentSubmissions;

  /// No description provided for @managerOverview.
  ///
  /// In en, this message translates to:
  /// **'Manager overview'**
  String get managerOverview;

  /// No description provided for @yourWorkOverview.
  ///
  /// In en, this message translates to:
  /// **'Your work overview'**
  String get yourWorkOverview;

  /// No description provided for @couldNotLoadDashboard.
  ///
  /// In en, this message translates to:
  /// **'Could not load dashboard: {error}'**
  String couldNotLoadDashboard(Object error);

  /// No description provided for @activeWorkers.
  ///
  /// In en, this message translates to:
  /// **'Active workers'**
  String get activeWorkers;

  /// No description provided for @activeStyles.
  ///
  /// In en, this message translates to:
  /// **'Active styles'**
  String get activeStyles;

  /// No description provided for @openOrders.
  ///
  /// In en, this message translates to:
  /// **'Open orders'**
  String get openOrders;

  /// No description provided for @pendingApprovals.
  ///
  /// In en, this message translates to:
  /// **'Pending approvals'**
  String get pendingApprovals;

  /// No description provided for @thisWeek.
  ///
  /// In en, this message translates to:
  /// **'This week ({week})'**
  String thisWeek(Object week);

  /// No description provided for @approvedPiecesAndAmount.
  ///
  /// In en, this message translates to:
  /// **'{pieces} approved pieces • {amount}'**
  String approvedPiecesAndAmount(Object amount, Object pieces);

  /// No description provided for @masterData.
  ///
  /// In en, this message translates to:
  /// **'Master data'**
  String get masterData;

  /// No description provided for @garmentStylesTile.
  ///
  /// In en, this message translates to:
  /// **'Garment styles'**
  String get garmentStylesTile;

  /// No description provided for @garmentStylesHint.
  ///
  /// In en, this message translates to:
  /// **'Create styles and map operations/rates'**
  String get garmentStylesHint;

  /// No description provided for @stitchingOperationsTile.
  ///
  /// In en, this message translates to:
  /// **'Stitching operations'**
  String get stitchingOperationsTile;

  /// No description provided for @stitchingOperationsHint.
  ///
  /// In en, this message translates to:
  /// **'Reusable operations with default rates'**
  String get stitchingOperationsHint;

  /// No description provided for @workersTile.
  ///
  /// In en, this message translates to:
  /// **'Workers'**
  String get workersTile;

  /// No description provided for @workersHint.
  ///
  /// In en, this message translates to:
  /// **'Worker records and login access'**
  String get workersHint;

  /// No description provided for @readyForToday.
  ///
  /// In en, this message translates to:
  /// **'Ready for today'**
  String get readyForToday;

  /// No description provided for @workerHint.
  ///
  /// In en, this message translates to:
  /// **'Use \"My Work\" to submit completed pieces and \"Earnings\" to track approvals and payments.'**
  String get workerHint;

  /// No description provided for @changePassword.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get changePassword;

  /// No description provided for @currentPassword.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get currentPassword;

  /// No description provided for @newPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get newPassword;

  /// No description provided for @confirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get confirmPassword;

  /// No description provided for @passwordsDoNotMatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match.'**
  String get passwordsDoNotMatch;

  /// No description provided for @passwordChanged.
  ///
  /// In en, this message translates to:
  /// **'Password changed.'**
  String get passwordChanged;

  /// No description provided for @resetWorkerPassword.
  ///
  /// In en, this message translates to:
  /// **'Reset worker password'**
  String get resetWorkerPassword;

  /// No description provided for @loginAccess.
  ///
  /// In en, this message translates to:
  /// **'Login access'**
  String get loginAccess;

  /// No description provided for @activateLogin.
  ///
  /// In en, this message translates to:
  /// **'Activate login'**
  String get activateLogin;

  /// No description provided for @deactivateLogin.
  ///
  /// In en, this message translates to:
  /// **'Deactivate login'**
  String get deactivateLogin;

  /// No description provided for @admin.
  ///
  /// In en, this message translates to:
  /// **'Admin'**
  String get admin;

  /// No description provided for @qty.
  ///
  /// In en, this message translates to:
  /// **'Qty {value}'**
  String qty(Object value);

  /// No description provided for @approvedQty.
  ///
  /// In en, this message translates to:
  /// **'approved {value}'**
  String approvedQty(Object value);

  /// No description provided for @piecesCount.
  ///
  /// In en, this message translates to:
  /// **'{count} pieces'**
  String piecesCount(Object count);

  /// No description provided for @weeksCount.
  ///
  /// In en, this message translates to:
  /// **'{count} week(s)'**
  String weeksCount(Object count);

  /// No description provided for @rateSnapshot.
  ///
  /// In en, this message translates to:
  /// **'Rate snapshot'**
  String get rateSnapshot;

  /// No description provided for @invalidLogin.
  ///
  /// In en, this message translates to:
  /// **'Invalid username or password.'**
  String get invalidLogin;

  /// No description provided for @resetPasswordFor.
  ///
  /// In en, this message translates to:
  /// **'Reset password for {name}'**
  String resetPasswordFor(Object name);

  /// No description provided for @loginDisabled.
  ///
  /// In en, this message translates to:
  /// **'Login disabled'**
  String get loginDisabled;

  /// No description provided for @loginEnabled.
  ///
  /// In en, this message translates to:
  /// **'Login enabled'**
  String get loginEnabled;

  /// No description provided for @saved.
  ///
  /// In en, this message translates to:
  /// **'Saved.'**
  String get saved;

  /// No description provided for @workerLoginMissing.
  ///
  /// In en, this message translates to:
  /// **'No login is linked to this worker.'**
  String get workerLoginMissing;

  /// No description provided for @noStatusSubmissions.
  ///
  /// In en, this message translates to:
  /// **'No {status} submissions'**
  String noStatusSubmissions(Object status);

  /// No description provided for @styleWise.
  ///
  /// In en, this message translates to:
  /// **'Style-wise'**
  String get styleWise;

  /// No description provided for @noStyleProduction.
  ///
  /// In en, this message translates to:
  /// **'No production data by style'**
  String get noStyleProduction;

  /// No description provided for @noStyleProductionHint.
  ///
  /// In en, this message translates to:
  /// **'Submissions will be grouped by style, order, operation and worker here.'**
  String get noStyleProductionHint;

  /// No description provided for @completedApproved.
  ///
  /// In en, this message translates to:
  /// **'Completed {completed} • Approved {approved}'**
  String completedApproved(Object approved, Object completed);

  /// No description provided for @loadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load data'**
  String get loadError;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @operation.
  ///
  /// In en, this message translates to:
  /// **'Operation'**
  String get operation;

  /// No description provided for @createOperationFirst.
  ///
  /// In en, this message translates to:
  /// **'Create an operation first.'**
  String get createOperationFirst;

  /// No description provided for @addWorkersFirst.
  ///
  /// In en, this message translates to:
  /// **'Add active workers first.'**
  String get addWorkersFirst;

  /// No description provided for @mapOperationsFirst.
  ///
  /// In en, this message translates to:
  /// **'Map operations to this style first.'**
  String get mapOperationsFirst;

  /// No description provided for @assignmentsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} assignments'**
  String assignmentsCount(Object count);

  /// No description provided for @dueDate.
  ///
  /// In en, this message translates to:
  /// **'Due: {value}'**
  String dueDate(Object value);

  /// No description provided for @order.
  ///
  /// In en, this message translates to:
  /// **'Order'**
  String get order;

  /// No description provided for @styleLabel.
  ///
  /// In en, this message translates to:
  /// **'Style: {value}'**
  String styleLabel(Object value);

  /// No description provided for @markPaidConfirm.
  ///
  /// In en, this message translates to:
  /// **'Mark {week} for {worker} as paid?\n\nAmount: {amount}\n\nThis action records payment and prevents double payment for the same approved submissions.'**
  String markPaidConfirm(Object amount, Object week, Object worker);

  /// No description provided for @couldNotMarkPaid.
  ///
  /// In en, this message translates to:
  /// **'Could not mark paid: {error}'**
  String couldNotMarkPaid(Object error);

  /// No description provided for @approvedPiecesWeeks.
  ///
  /// In en, this message translates to:
  /// **'{pieces} approved pieces across {weeks} week(s)'**
  String approvedPiecesWeeks(Object pieces, Object weeks);

  /// No description provided for @paidLabel.
  ///
  /// In en, this message translates to:
  /// **'Paid: {value}'**
  String paidLabel(Object value);

  /// No description provided for @balanceLabel.
  ///
  /// In en, this message translates to:
  /// **'Balance: {value}'**
  String balanceLabel(Object value);

  /// No description provided for @removeAssignmentConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove this assignment?'**
  String get removeAssignmentConfirm;

  /// No description provided for @removeOperationMappingConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove this operation from the style?'**
  String get removeOperationMappingConfirm;

  /// No description provided for @allWeeks.
  ///
  /// In en, this message translates to:
  /// **'All weeks'**
  String get allWeeks;

  /// No description provided for @allWorkers.
  ///
  /// In en, this message translates to:
  /// **'All workers'**
  String get allWorkers;

  /// No description provided for @allStyles.
  ///
  /// In en, this message translates to:
  /// **'All styles'**
  String get allStyles;

  /// No description provided for @allOperations.
  ///
  /// In en, this message translates to:
  /// **'All operations'**
  String get allOperations;

  /// No description provided for @weekLabel.
  ///
  /// In en, this message translates to:
  /// **'Week: {value}'**
  String weekLabel(Object value);

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @searchWorkers.
  ///
  /// In en, this message translates to:
  /// **'Search name, phone or skill'**
  String get searchWorkers;

  /// No description provided for @searchOperations.
  ///
  /// In en, this message translates to:
  /// **'Search operation name'**
  String get searchOperations;

  /// No description provided for @searchStyles.
  ///
  /// In en, this message translates to:
  /// **'Search style'**
  String get searchStyles;

  /// No description provided for @noMatches.
  ///
  /// In en, this message translates to:
  /// **'No matching records'**
  String get noMatches;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @duplicateWorker.
  ///
  /// In en, this message translates to:
  /// **'A worker with this name already exists.'**
  String get duplicateWorker;

  /// No description provided for @invalidWorkerName.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid worker name'**
  String get invalidWorkerName;

  /// No description provided for @invalidPhone.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid phone number'**
  String get invalidPhone;

  /// No description provided for @duplicateOperation.
  ///
  /// In en, this message translates to:
  /// **'An operation with this name already exists.'**
  String get duplicateOperation;

  /// No description provided for @invalidOperationName.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid operation name'**
  String get invalidOperationName;

  /// No description provided for @operationExamples.
  ///
  /// In en, this message translates to:
  /// **'E.g. shoulder joining, neck rib attachment, armhole stitching, bottom hemming, side stitching'**
  String get operationExamples;

  /// No description provided for @operationInUse.
  ///
  /// In en, this message translates to:
  /// **'This operation is used by existing production records and cannot be changed or deleted.'**
  String get operationInUse;

  /// No description provided for @mappingInUse.
  ///
  /// In en, this message translates to:
  /// **'This rate is linked to existing assignments and cannot be removed.'**
  String get mappingInUse;

  /// No description provided for @deactivateWorker.
  ///
  /// In en, this message translates to:
  /// **'Deactivate worker'**
  String get deactivateWorker;

  /// No description provided for @activateWorker.
  ///
  /// In en, this message translates to:
  /// **'Activate worker'**
  String get activateWorker;

  /// No description provided for @deactivateOperation.
  ///
  /// In en, this message translates to:
  /// **'Deactivate operation'**
  String get deactivateOperation;

  /// No description provided for @activateOperation.
  ///
  /// In en, this message translates to:
  /// **'Activate operation'**
  String get activateOperation;

  /// No description provided for @deactivateWorkerConfirm.
  ///
  /// In en, this message translates to:
  /// **'Deactivate {name}? Past production, earnings and payments will be preserved.'**
  String deactivateWorkerConfirm(Object name);

  /// No description provided for @deactivateOperationConfirm.
  ///
  /// In en, this message translates to:
  /// **'Deactivate {name}? Existing assignments and rates will be preserved.'**
  String deactivateOperationConfirm(Object name);

  /// No description provided for @editRate.
  ///
  /// In en, this message translates to:
  /// **'Edit rate'**
  String get editRate;

  /// No description provided for @invalidUsername.
  ///
  /// In en, this message translates to:
  /// **'Username must be at least 3 characters.'**
  String get invalidUsername;

  /// No description provided for @searchOrders.
  ///
  /// In en, this message translates to:
  /// **'Search order number or customer'**
  String get searchOrders;

  /// No description provided for @dueFrom.
  ///
  /// In en, this message translates to:
  /// **'Due from'**
  String get dueFrom;

  /// No description provided for @dueTo.
  ///
  /// In en, this message translates to:
  /// **'Due to'**
  String get dueTo;

  /// No description provided for @filters.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get filters;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @applyFilters.
  ///
  /// In en, this message translates to:
  /// **'Apply filters'**
  String get applyFilters;

  /// No description provided for @clearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get clearFilters;

  /// No description provided for @editOrder.
  ///
  /// In en, this message translates to:
  /// **'Edit order'**
  String get editOrder;

  /// No description provided for @orderStatus.
  ///
  /// In en, this message translates to:
  /// **'Order status'**
  String get orderStatus;

  /// No description provided for @orderHistoryLocked.
  ///
  /// In en, this message translates to:
  /// **'This order has production history. Order number, style and quantity are locked.'**
  String get orderHistoryLocked;

  /// No description provided for @closeOrderConfirm.
  ///
  /// In en, this message translates to:
  /// **'Close {orderNo}? New assignments and submissions will be blocked. Existing records will be preserved.'**
  String closeOrderConfirm(Object orderNo);

  /// No description provided for @reopenOrderConfirm.
  ///
  /// In en, this message translates to:
  /// **'Reopen {orderNo}?'**
  String reopenOrderConfirm(Object orderNo);

  /// No description provided for @productionProgress.
  ///
  /// In en, this message translates to:
  /// **'Production progress'**
  String get productionProgress;

  /// No description provided for @assignedPieces.
  ///
  /// In en, this message translates to:
  /// **'Assigned pieces'**
  String get assignedPieces;

  /// No description provided for @submittedPieces.
  ///
  /// In en, this message translates to:
  /// **'Submitted pieces'**
  String get submittedPieces;

  /// No description provided for @operationProgress.
  ///
  /// In en, this message translates to:
  /// **'Operation-wise progress'**
  String get operationProgress;

  /// No description provided for @workerProgress.
  ///
  /// In en, this message translates to:
  /// **'Worker-wise progress'**
  String get workerProgress;

  /// No description provided for @assignedOperations.
  ///
  /// In en, this message translates to:
  /// **'Assigned operations'**
  String get assignedOperations;

  /// No description provided for @sharedOperations.
  ///
  /// In en, this message translates to:
  /// **'Shared operations'**
  String get sharedOperations;

  /// No description provided for @currentRate.
  ///
  /// In en, this message translates to:
  /// **'Current rate'**
  String get currentRate;

  /// No description provided for @rateSnapshotHint.
  ///
  /// In en, this message translates to:
  /// **'This rate is stored with the assignment. Later rate changes will not alter it.'**
  String get rateSnapshotHint;

  /// No description provided for @deactivateAssignment.
  ///
  /// In en, this message translates to:
  /// **'Deactivate assignment'**
  String get deactivateAssignment;

  /// No description provided for @activateAssignment.
  ///
  /// In en, this message translates to:
  /// **'Activate assignment'**
  String get activateAssignment;

  /// No description provided for @deactivateAssignmentConfirm.
  ///
  /// In en, this message translates to:
  /// **'Deactivate this assignment? Past submissions and earnings will be preserved.'**
  String get deactivateAssignmentConfirm;

  /// No description provided for @allOperationsAssigned.
  ///
  /// In en, this message translates to:
  /// **'All operations are already assigned to this worker.'**
  String get allOperationsAssigned;

  /// No description provided for @quantityExceeded.
  ///
  /// In en, this message translates to:
  /// **'Quantity cannot exceed the order quantity for this operation.'**
  String get quantityExceeded;

  /// No description provided for @invalidOrderNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid order number'**
  String get invalidOrderNumber;

  /// No description provided for @duplicateOrder.
  ///
  /// In en, this message translates to:
  /// **'Order number already exists.'**
  String get duplicateOrder;

  /// No description provided for @orderHistoryError.
  ///
  /// In en, this message translates to:
  /// **'Orders with production history cannot change order number, style or quantity.'**
  String get orderHistoryError;

  /// No description provided for @orderClosedAssign.
  ///
  /// In en, this message translates to:
  /// **'This order is closed. Reopen it before assigning work.'**
  String get orderClosedAssign;

  /// No description provided for @assignmentInactive.
  ///
  /// In en, this message translates to:
  /// **'This assignment is inactive.'**
  String get assignmentInactive;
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
      <String>['en', 'ta'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ta':
      return AppLocalizationsTa();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
