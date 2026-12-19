enum UserRole { manager, worker }

extension UserRoleX on UserRole {
  String get value => name;
  static UserRole from(String v) => UserRole.values.firstWhere(
    (e) => e.name == v,
    orElse: () => UserRole.worker,
  );
}

class AppUser {
  final String id;
  final String name;
  final String username;
  final String passwordHash;
  final String salt;
  final UserRole role;
  final String? workerId;
  final bool isActive;
  final String createdAt;

  const AppUser({
    required this.id,
    required this.name,
    required this.username,
    required this.passwordHash,
    required this.salt,
    required this.role,
    this.workerId,
    required this.isActive,
    required this.createdAt,
  });

  Map<String, Object?> toMap() => {
    'id': id,
    'name': name,
    'username': username,
    'password_hash': passwordHash,
    'salt': salt,
    'role': role.value,
    'worker_id': workerId,
    'is_active': isActive ? 1 : 0,
    'created_at': createdAt,
  };

  factory AppUser.fromMap(Map<String, Object?> m) => AppUser(
    id: m['id'] as String,
    name: m['name'] as String,
    username: m['username'] as String,
    passwordHash: m['password_hash'] as String,
    salt: m['salt'] as String,
    role: UserRoleX.from(m['role'] as String),
    workerId: m['worker_id'] as String?,
    isActive: (m['is_active'] as int) == 1,
    createdAt: m['created_at'] as String,
  );
}

class Worker {
  final String id;
  final String name;
  final String? phone;
  final String? skill;
  final bool isActive;
  final String createdAt;

  const Worker({
    required this.id,
    required this.name,
    this.phone,
    this.skill,
    required this.isActive,
    required this.createdAt,
  });

  Map<String, Object?> toMap() => {
    'id': id,
    'name': name,
    'phone': phone,
    'skill': skill,
    'is_active': isActive ? 1 : 0,
    'created_at': createdAt,
  };

  factory Worker.fromMap(Map<String, Object?> m) => Worker(
    id: m['id'] as String,
    name: m['name'] as String,
    phone: m['phone'] as String?,
    skill: m['skill'] as String?,
    isActive: (m['is_active'] as int) == 1,
    createdAt: m['created_at'] as String,
  );
}

class GarmentStyle {
  final String id;
  final String code;
  final String name;
  final String? description;
  final bool isActive;
  final String createdAt;

  const GarmentStyle({
    required this.id,
    required this.code,
    required this.name,
    this.description,
    required this.isActive,
    required this.createdAt,
  });

  Map<String, Object?> toMap() => {
    'id': id,
    'code': code,
    'name': name,
    'description': description,
    'is_active': isActive ? 1 : 0,
    'created_at': createdAt,
  };

  factory GarmentStyle.fromMap(Map<String, Object?> m) => GarmentStyle(
    id: m['id'] as String,
    code: m['code'] as String,
    name: m['name'] as String,
    description: m['description'] as String?,
    isActive: (m['is_active'] as int) == 1,
    createdAt: m['created_at'] as String,
  );
}

class Operation {
  final String id;
  final String name;
  final double defaultRate;
  final bool isActive;
  final String createdAt;

  const Operation({
    required this.id,
    required this.name,
    required this.defaultRate,
    required this.isActive,
    required this.createdAt,
  });

  Map<String, Object?> toMap() => {
    'id': id,
    'name': name,
    'default_rate': defaultRate,
    'is_active': isActive ? 1 : 0,
    'created_at': createdAt,
  };

  factory Operation.fromMap(Map<String, Object?> m) => Operation(
    id: m['id'] as String,
    name: m['name'] as String,
    defaultRate: (m['default_rate'] as num).toDouble(),
    isActive: (m['is_active'] as int) == 1,
    createdAt: m['created_at'] as String,
  );
}

class StyleOperation {
  final String id;
  final String styleId;
  final String operationId;
  final double rate;

  const StyleOperation({
    required this.id,
    required this.styleId,
    required this.operationId,
    required this.rate,
  });

  Map<String, Object?> toMap() => {
    'id': id,
    'style_id': styleId,
    'operation_id': operationId,
    'rate': rate,
  };
  factory StyleOperation.fromMap(Map<String, Object?> m) => StyleOperation(
    id: m['id'] as String,
    styleId: m['style_id'] as String,
    operationId: m['operation_id'] as String,
    rate: (m['rate'] as num).toDouble(),
  );
}

class Order {
  final String id;
  final String orderNo;
  final String customerName;
  final String styleId;
  final int quantity;
  final String status; // open/closed
  final String? dueDate; // yyyy-MM-dd
  final String createdAt;

  const Order({
    required this.id,
    required this.orderNo,
    required this.customerName,
    required this.styleId,
    required this.quantity,
    required this.status,
    this.dueDate,
    required this.createdAt,
  });

  Map<String, Object?> toMap() => {
    'id': id,
    'order_no': orderNo,
    'customer_name': customerName,
    'style_id': styleId,
    'quantity': quantity,
    'status': status,
    'due_date': dueDate,
    'created_at': createdAt,
  };

  factory Order.fromMap(Map<String, Object?> m) => Order(
    id: m['id'] as String,
    orderNo: m['order_no'] as String,
    customerName: m['customer_name'] as String,
    styleId: m['style_id'] as String,
    quantity: (m['quantity'] as num).toInt(),
    status: m['status'] as String,
    dueDate: m['due_date'] as String?,
    createdAt: m['created_at'] as String,
  );
}

class OrderAssignment {
  final String id;
  final String orderId;
  final String workerId;
  final String styleOperationId;
  final String operationId;
  final double rateSnapshot;
  final String assignedDate; // yyyy-MM-dd
  final String status; // active/inactive

  const OrderAssignment({
    required this.id,
    required this.orderId,
    required this.workerId,
    required this.styleOperationId,
    required this.operationId,
    required this.rateSnapshot,
    required this.assignedDate,
    required this.status,
  });

  Map<String, Object?> toMap() => {
    'id': id,
    'order_id': orderId,
    'worker_id': workerId,
    'style_operation_id': styleOperationId,
    'operation_id': operationId,
    'rate_snapshot': rateSnapshot,
    'assigned_date': assignedDate,
    'status': status,
  };

  factory OrderAssignment.fromMap(Map<String, Object?> m) => OrderAssignment(
    id: m['id'] as String,
    orderId: m['order_id'] as String,
    workerId: m['worker_id'] as String,
    styleOperationId: m['style_operation_id'] as String,
    operationId: m['operation_id'] as String,
    rateSnapshot: (m['rate_snapshot'] as num).toDouble(),
    assignedDate: m['assigned_date'] as String,
    status: m['status'] as String,
  );
}

class ProductionSubmission {
  final String id;
  final String assignmentId;
  final String workerId;
  final String orderId;
  final String operationId;
  final int quantity;
  final String workDate; // yyyy-MM-dd
  final String weekKey;
  final String status; // pending/approved/rejected
  final String submittedAt;
  final String? reviewedAt;
  final String? reviewedBy;
  final String? reviewerNote;
  final int? approvedQuantity;

  const ProductionSubmission({
    required this.id,
    required this.assignmentId,
    required this.workerId,
    required this.orderId,
    required this.operationId,
    required this.quantity,
    required this.workDate,
    required this.weekKey,
    required this.status,
    required this.submittedAt,
    this.reviewedAt,
    this.reviewedBy,
    this.reviewerNote,
    this.approvedQuantity,
  });

  Map<String, Object?> toMap() => {
    'id': id,
    'assignment_id': assignmentId,
    'worker_id': workerId,
    'order_id': orderId,
    'operation_id': operationId,
    'quantity': quantity,
    'work_date': workDate,
    'week_key': weekKey,
    'status': status,
    'submitted_at': submittedAt,
    'reviewed_at': reviewedAt,
    'reviewed_by': reviewedBy,
    'reviewer_note': reviewerNote,
    'approved_quantity': approvedQuantity,
  };

  factory ProductionSubmission.fromMap(Map<String, Object?> m) =>
      ProductionSubmission(
        id: m['id'] as String,
        assignmentId: m['assignment_id'] as String,
        workerId: m['worker_id'] as String,
        orderId: m['order_id'] as String,
        operationId: m['operation_id'] as String,
        quantity: (m['quantity'] as num).toInt(),
        workDate: m['work_date'] as String,
        weekKey: m['week_key'] as String,
        status: m['status'] as String,
        submittedAt: m['submitted_at'] as String,
        reviewedAt: m['reviewed_at'] as String?,
        reviewedBy: m['reviewed_by'] as String?,
        reviewerNote: m['reviewer_note'] as String?,
        approvedQuantity: (m['approved_quantity'] as num?)?.toInt(),
      );
}

class PaymentRecord {
  final String id;
  final String workerId;
  final String weekKey;
  final double grossAmount;
  final String status; // unpaid/paid
  final String? paidAt;
  final String? note;
  final String createdAt;

  const PaymentRecord({
    required this.id,
    required this.workerId,
    required this.weekKey,
    required this.grossAmount,
    required this.status,
    this.paidAt,
    this.note,
    required this.createdAt,
  });

  Map<String, Object?> toMap() => {
    'id': id,
    'worker_id': workerId,
    'week_key': weekKey,
    'gross_amount': grossAmount,
    'status': status,
    'paid_at': paidAt,
    'note': note,
    'created_at': createdAt,
  };

  factory PaymentRecord.fromMap(Map<String, Object?> m) => PaymentRecord(
    id: m['id'] as String,
    workerId: m['worker_id'] as String,
    weekKey: m['week_key'] as String,
    grossAmount: (m['gross_amount'] as num).toDouble(),
    status: m['status'] as String,
    paidAt: m['paid_at'] as String?,
    note: m['note'] as String?,
    createdAt: m['created_at'] as String,
  );
}
