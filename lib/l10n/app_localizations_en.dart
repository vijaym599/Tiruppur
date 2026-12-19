// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Tiruppur Line Manager';

  @override
  String get login => 'Login';

  @override
  String get username => 'Username';

  @override
  String get password => 'Password';

  @override
  String get logout => 'Logout';

  @override
  String get dashboard => 'Dashboard';

  @override
  String get styles => 'Styles';

  @override
  String get style => 'Style';

  @override
  String get operations => 'Operations';

  @override
  String get workers => 'Workers';

  @override
  String get orders => 'Orders';

  @override
  String get submissions => 'Submissions';

  @override
  String get approvals => 'Approvals';

  @override
  String get payments => 'Payments';

  @override
  String get reports => 'Reports';

  @override
  String get settings => 'Settings';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get add => 'Add';

  @override
  String get edit => 'Edit';

  @override
  String get delete => 'Delete';

  @override
  String get name => 'Name';

  @override
  String get status => 'Status';

  @override
  String get active => 'Active';

  @override
  String get inactive => 'Inactive';

  @override
  String get submit => 'Submit';

  @override
  String get approve => 'Approve';

  @override
  String get reject => 'Reject';

  @override
  String get pending => 'Pending';

  @override
  String get approved => 'Approved';

  @override
  String get rejected => 'Rejected';

  @override
  String get paid => 'Paid';

  @override
  String get unpaid => 'Unpaid';

  @override
  String get quantity => 'Quantity';

  @override
  String get rate => 'Rate';

  @override
  String get amount => 'Amount';

  @override
  String get date => 'Date';

  @override
  String get week => 'Week';

  @override
  String get total => 'Total';

  @override
  String get noData => 'No data yet';

  @override
  String get requiredField => 'This field is required';

  @override
  String get invalidNumber => 'Enter a valid number';

  @override
  String get theme => 'Theme';

  @override
  String get language => 'Language';

  @override
  String get system => 'System';

  @override
  String get light => 'Light';

  @override
  String get dark => 'Dark';

  @override
  String get english => 'English';

  @override
  String get tamil => 'Tamil';

  @override
  String get manager => 'Manager';

  @override
  String get worker => 'Worker';

  @override
  String get myWork => 'My Work';

  @override
  String get myEarnings => 'My Earnings';

  @override
  String get welcome => 'Welcome';

  @override
  String get home => 'Home';

  @override
  String get signIn => 'Sign in';

  @override
  String get signInPrompt =>
      'Sign in to manage production, approvals and earnings.';

  @override
  String get defaultManagerLogin =>
      'Default manager login: manager / manager123';

  @override
  String get required => 'Required';

  @override
  String get selectStyle => 'Select a style';

  @override
  String get enterValidQuantity => 'Enter a valid quantity';

  @override
  String get enterValidRate => 'Enter a valid rate';

  @override
  String get saving => 'Saving...';

  @override
  String errorPrefix(Object value) {
    return 'Error: $value';
  }

  @override
  String couldNotSave(Object error) {
    return 'Could not save: $error';
  }

  @override
  String get noDetails => 'No details';

  @override
  String get open => 'Open';

  @override
  String get closed => 'Closed';

  @override
  String get addWorker => 'Add worker';

  @override
  String get editWorker => 'Edit worker';

  @override
  String get workerName => 'Worker name';

  @override
  String get phoneOptional => 'Phone (optional)';

  @override
  String get skillOptional => 'Skill / section (optional)';

  @override
  String get createLogin => 'Create login for worker';

  @override
  String get createLoginHint => 'Worker can sign in to submit production';

  @override
  String get loginUsername => 'Login username';

  @override
  String get temporaryPassword => 'Temporary password';

  @override
  String minCharacters(Object count) {
    return 'Min $count characters';
  }

  @override
  String get noWorkers => 'No workers yet';

  @override
  String get noWorkersHint => 'Add workers and optionally create their login.';

  @override
  String get garmentStyles => 'Garment Styles';

  @override
  String get noStyles => 'No styles yet';

  @override
  String get noStylesHint => 'Add a garment style to start creating orders.';

  @override
  String get addStyle => 'Add style';

  @override
  String get editStyle => 'Edit style';

  @override
  String get styleCode => 'Style code (e.g. ST-101)';

  @override
  String get styleName => 'Style name';

  @override
  String get descriptionOptional => 'Description (optional)';

  @override
  String get noOperations => 'No operations yet';

  @override
  String get noOperationsHint =>
      'Add reusable stitching operations with default rates.';

  @override
  String get addOperation => 'Add operation';

  @override
  String get editOperation => 'Edit operation';

  @override
  String get operationName => 'Operation name (e.g. Sleeve attach)';

  @override
  String get defaultRate => 'Default rate per piece';

  @override
  String get operationsAndRates => 'Operations & rates';

  @override
  String get addOperationToStyle => 'Add operation to style';

  @override
  String get ratePerPiece => 'Rate per piece';

  @override
  String get perPiece => '/ piece';

  @override
  String get noOperationsMapped => 'No operations mapped';

  @override
  String get noOperationsMappedHint =>
      'Add stitching operations and their piece rates for this style.';

  @override
  String get noOrders => 'No orders yet';

  @override
  String get noOrdersHint =>
      'Create an order, then assign operations to workers.';

  @override
  String get createOrder => 'Create order';

  @override
  String get newOrder => 'New order';

  @override
  String get orderNumber => 'Order number';

  @override
  String get customerName => 'Customer name';

  @override
  String get garmentStyle => 'Garment style';

  @override
  String get orderQuantity => 'Order quantity (pieces)';

  @override
  String get dueDateOptional => 'Due date (optional)';

  @override
  String get assignOperationToWorker => 'Assign operation to worker';

  @override
  String get assign => 'Assign';

  @override
  String get workerAssignments => 'Worker assignments';

  @override
  String get noAssignments => 'No assignments';

  @override
  String get noAssignmentsHint =>
      'When a manager assigns work to you, it will appear here.';

  @override
  String get close => 'Close';

  @override
  String get reopen => 'Reopen';

  @override
  String get orderNotFound => 'Order not found';

  @override
  String get submitProduction => 'Submit production';

  @override
  String workDate(Object value) {
    return 'Work date: $value';
  }

  @override
  String get completedPieces => 'Completed pieces';

  @override
  String get submitForApproval => 'Submit for approval';

  @override
  String get submissionSent => 'Submission sent for approval.';

  @override
  String get workerView => 'Worker view';

  @override
  String get managerReviewHint =>
      'Sign in as a worker to submit production. Managers review in Approvals.';

  @override
  String get noWorkerProfile => 'No worker profile linked';

  @override
  String get linkWorkerHint =>
      'Ask the manager to link this login to a worker record.';

  @override
  String get assignedWork => 'Assigned work';

  @override
  String get mySubmissions => 'My submissions';

  @override
  String get noAssignmentsYet => 'No assignments yet';

  @override
  String get noSubmissionsYet => 'No submissions yet.';

  @override
  String get reviewSubmission => 'Review submission';

  @override
  String submittedQty(Object value) {
    return 'Submitted qty: $value';
  }

  @override
  String get approvedQuantity => 'Approved quantity';

  @override
  String get noteOptional => 'Note (optional)';

  @override
  String get rejectReasonHint => 'Reason required when rejecting';

  @override
  String get rejectReasonRequired => 'Please enter a rejection reason.';

  @override
  String get invalidApprovedQuantity =>
      'Approved quantity must be greater than 0 and not more than submitted quantity.';

  @override
  String get submissionApproved => 'Submission approved.';

  @override
  String get submissionRejected => 'Submission rejected.';

  @override
  String get managerOnly => 'Manager access only';

  @override
  String get managerOnlyHint => 'Only managers can review submissions.';

  @override
  String get review => 'Review';

  @override
  String reviewedBy(Object name) {
    return 'Reviewed by: $name';
  }

  @override
  String noteLabel(Object note) {
    return 'Note: $note';
  }

  @override
  String get reviewHistory => 'Review history';

  @override
  String get noReviewHistory => 'No review history yet.';

  @override
  String get requestCorrection => 'Request correction';

  @override
  String get correctionReason => 'Correction reason';

  @override
  String get correctionReasonRequired => 'Please enter a correction reason.';

  @override
  String get reopenForReview => 'Reopen for review';

  @override
  String get submissionReopened => 'Submission reopened for correction.';

  @override
  String get allDates => 'All dates';

  @override
  String get pickDate => 'Pick date';

  @override
  String get alreadyPaidWeek => 'This week is already marked as paid.';

  @override
  String get paymentMarkedPaid => 'Payment marked as paid.';

  @override
  String get markAsPaid => 'Mark as paid';

  @override
  String get markPaid => 'Mark paid';

  @override
  String get recordAndPay => 'Record & Pay';

  @override
  String get changeWeek => 'Change week';

  @override
  String get earningsHint =>
      'Earnings are calculated from approved pieces x operation rate snapshot.';

  @override
  String get noApprovedEarnings => 'No approved earnings for this week';

  @override
  String get noApprovedEarningsHint =>
      'Approve worker submissions to generate weekly salary records.';

  @override
  String get notRecorded => 'Not recorded yet';

  @override
  String recordStatus(Object status) {
    return 'Record: $status';
  }

  @override
  String get earningsSummary => 'Earnings summary';

  @override
  String get approvedPieces => 'Approved pieces';

  @override
  String get approvedEarnings => 'Approved earnings';

  @override
  String get paidAmount => 'Paid amount';

  @override
  String get balance => 'Balance (approved - paid)';

  @override
  String get pendingPieces => 'Pending pieces';

  @override
  String get paymentHistory => 'Payment history';

  @override
  String get noPaymentRecords => 'No payment records yet.';

  @override
  String get weekly => 'Weekly';

  @override
  String get workerWise => 'Worker-wise';

  @override
  String get operationReport => 'Operations';

  @override
  String currentWeek(Object week) {
    return 'Current week ($week)';
  }

  @override
  String get noApprovedProduction => 'No approved production this week';

  @override
  String get noApprovedProductionHint =>
      'Approved submissions will appear here.';

  @override
  String get noWorkerEarnings => 'No worker earnings yet';

  @override
  String get noWorkerEarningsHint =>
      'Approve submissions to see worker-wise reports.';

  @override
  String get noApprovedOperation => 'No approved operation data';

  @override
  String get noApprovedOperationHint =>
      'Approved submissions will be grouped by operation here.';

  @override
  String get myReport => 'My report';

  @override
  String get recentSubmissions => 'Recent submissions';

  @override
  String get managerOverview => 'Manager overview';

  @override
  String get yourWorkOverview => 'Your work overview';

  @override
  String couldNotLoadDashboard(Object error) {
    return 'Could not load dashboard: $error';
  }

  @override
  String get activeWorkers => 'Active workers';

  @override
  String get activeStyles => 'Active styles';

  @override
  String get openOrders => 'Open orders';

  @override
  String get pendingApprovals => 'Pending approvals';

  @override
  String thisWeek(Object week) {
    return 'This week ($week)';
  }

  @override
  String approvedPiecesAndAmount(Object amount, Object pieces) {
    return '$pieces approved pieces • $amount';
  }

  @override
  String get masterData => 'Master data';

  @override
  String get garmentStylesTile => 'Garment styles';

  @override
  String get garmentStylesHint => 'Create styles and map operations/rates';

  @override
  String get stitchingOperationsTile => 'Stitching operations';

  @override
  String get stitchingOperationsHint =>
      'Reusable operations with default rates';

  @override
  String get workersTile => 'Workers';

  @override
  String get workersHint => 'Worker records and login access';

  @override
  String get readyForToday => 'Ready for today';

  @override
  String get workerHint =>
      'Use \"My Work\" to submit completed pieces and \"Earnings\" to track approvals and payments.';

  @override
  String get changePassword => 'Change password';

  @override
  String get currentPassword => 'Current password';

  @override
  String get newPassword => 'New password';

  @override
  String get confirmPassword => 'Confirm password';

  @override
  String get passwordsDoNotMatch => 'Passwords do not match.';

  @override
  String get passwordChanged => 'Password changed.';

  @override
  String get resetWorkerPassword => 'Reset worker password';

  @override
  String get loginAccess => 'Login access';

  @override
  String get activateLogin => 'Activate login';

  @override
  String get deactivateLogin => 'Deactivate login';

  @override
  String get admin => 'Admin';

  @override
  String qty(Object value) {
    return 'Qty $value';
  }

  @override
  String approvedQty(Object value) {
    return 'approved $value';
  }

  @override
  String piecesCount(Object count) {
    return '$count pieces';
  }

  @override
  String weeksCount(Object count) {
    return '$count week(s)';
  }

  @override
  String get rateSnapshot => 'Rate snapshot';

  @override
  String get invalidLogin => 'Invalid username or password.';

  @override
  String resetPasswordFor(Object name) {
    return 'Reset password for $name';
  }

  @override
  String get loginDisabled => 'Login disabled';

  @override
  String get loginEnabled => 'Login enabled';

  @override
  String get saved => 'Saved.';

  @override
  String get workerLoginMissing => 'No login is linked to this worker.';

  @override
  String noStatusSubmissions(Object status) {
    return 'No $status submissions';
  }

  @override
  String get styleWise => 'Style-wise';

  @override
  String get noStyleProduction => 'No production data by style';

  @override
  String get noStyleProductionHint =>
      'Submissions will be grouped by style, order, operation and worker here.';

  @override
  String completedApproved(Object approved, Object completed) {
    return 'Completed $completed • Approved $approved';
  }

  @override
  String get loadError => 'Could not load data';

  @override
  String get retry => 'Retry';

  @override
  String get operation => 'Operation';

  @override
  String get createOperationFirst => 'Create an operation first.';

  @override
  String get addWorkersFirst => 'Add active workers first.';

  @override
  String get mapOperationsFirst => 'Map operations to this style first.';

  @override
  String assignmentsCount(Object count) {
    return '$count assignments';
  }

  @override
  String dueDate(Object value) {
    return 'Due: $value';
  }

  @override
  String get order => 'Order';

  @override
  String styleLabel(Object value) {
    return 'Style: $value';
  }

  @override
  String markPaidConfirm(Object amount, Object week, Object worker) {
    return 'Mark $week for $worker as paid?\n\nAmount: $amount\n\nThis action records payment and prevents double payment for the same approved submissions.';
  }

  @override
  String couldNotMarkPaid(Object error) {
    return 'Could not mark paid: $error';
  }

  @override
  String approvedPiecesWeeks(Object pieces, Object weeks) {
    return '$pieces approved pieces across $weeks week(s)';
  }

  @override
  String paidLabel(Object value) {
    return 'Paid: $value';
  }

  @override
  String balanceLabel(Object value) {
    return 'Balance: $value';
  }

  @override
  String get removeAssignmentConfirm => 'Remove this assignment?';

  @override
  String get removeOperationMappingConfirm =>
      'Remove this operation from the style?';

  @override
  String get allWeeks => 'All weeks';

  @override
  String get allWorkers => 'All workers';

  @override
  String get allStyles => 'All styles';

  @override
  String get allOperations => 'All operations';

  @override
  String weekLabel(Object value) {
    return 'Week: $value';
  }

  @override
  String get search => 'Search';

  @override
  String get searchWorkers => 'Search name, phone or skill';

  @override
  String get searchOperations => 'Search operation name';

  @override
  String get searchStyles => 'Search style';

  @override
  String get noMatches => 'No matching records';

  @override
  String get all => 'All';

  @override
  String get duplicateWorker => 'A worker with this name already exists.';

  @override
  String get invalidWorkerName => 'Enter a valid worker name';

  @override
  String get invalidPhone => 'Enter a valid phone number';

  @override
  String get duplicateOperation =>
      'An operation with this name already exists.';

  @override
  String get invalidOperationName => 'Enter a valid operation name';

  @override
  String get operationExamples =>
      'E.g. shoulder joining, neck rib attachment, armhole stitching, bottom hemming, side stitching';

  @override
  String get operationInUse =>
      'This operation is used by existing production records and cannot be changed or deleted.';

  @override
  String get mappingInUse =>
      'This rate is linked to existing assignments and cannot be removed.';

  @override
  String get deactivateWorker => 'Deactivate worker';

  @override
  String get activateWorker => 'Activate worker';

  @override
  String get deactivateOperation => 'Deactivate operation';

  @override
  String get activateOperation => 'Activate operation';

  @override
  String deactivateWorkerConfirm(Object name) {
    return 'Deactivate $name? Past production, earnings and payments will be preserved.';
  }

  @override
  String deactivateOperationConfirm(Object name) {
    return 'Deactivate $name? Existing assignments and rates will be preserved.';
  }

  @override
  String get editRate => 'Edit rate';

  @override
  String get invalidUsername => 'Username must be at least 3 characters.';

  @override
  String get searchOrders => 'Search order number or customer';

  @override
  String get dueFrom => 'Due from';

  @override
  String get dueTo => 'Due to';

  @override
  String get filters => 'Filters';

  @override
  String get clear => 'Clear';

  @override
  String get applyFilters => 'Apply filters';

  @override
  String get clearFilters => 'Clear filters';

  @override
  String get editOrder => 'Edit order';

  @override
  String get orderStatus => 'Order status';

  @override
  String get orderHistoryLocked =>
      'This order has production history. Order number, style and quantity are locked.';

  @override
  String closeOrderConfirm(Object orderNo) {
    return 'Close $orderNo? New assignments and submissions will be blocked. Existing records will be preserved.';
  }

  @override
  String reopenOrderConfirm(Object orderNo) {
    return 'Reopen $orderNo?';
  }

  @override
  String get productionProgress => 'Production progress';

  @override
  String get assignedPieces => 'Assigned pieces';

  @override
  String get submittedPieces => 'Submitted pieces';

  @override
  String get operationProgress => 'Operation-wise progress';

  @override
  String get workerProgress => 'Worker-wise progress';

  @override
  String get assignedOperations => 'Assigned operations';

  @override
  String get sharedOperations => 'Shared operations';

  @override
  String get currentRate => 'Current rate';

  @override
  String get rateSnapshotHint =>
      'This rate is stored with the assignment. Later rate changes will not alter it.';

  @override
  String get deactivateAssignment => 'Deactivate assignment';

  @override
  String get activateAssignment => 'Activate assignment';

  @override
  String get deactivateAssignmentConfirm =>
      'Deactivate this assignment? Past submissions and earnings will be preserved.';

  @override
  String get allOperationsAssigned =>
      'All operations are already assigned to this worker.';

  @override
  String get quantityExceeded =>
      'Quantity cannot exceed the order quantity for this operation.';

  @override
  String get invalidOrderNumber => 'Enter a valid order number';

  @override
  String get duplicateOrder => 'Order number already exists.';

  @override
  String get orderHistoryError =>
      'Orders with production history cannot change order number, style or quantity.';

  @override
  String get orderClosedAssign =>
      'This order is closed. Reopen it before assigning work.';

  @override
  String get assignmentInactive => 'This assignment is inactive.';
}
