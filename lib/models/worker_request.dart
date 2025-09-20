// lib/models/worker_request.dart

import 'package:cloud_firestore/cloud_firestore.dart';

class WorkerRequest {
  final String? id;
  final String? userId;
  final String name;
  final String email;
  final String? phone;
  final String status;
  final DateTime? createdAt;
  final DateTime? approvedAt;
  final DateTime? rejectedAt;
  final String? approvedBy;
  final String? rejectedBy;
  final String? rejectionReason;

  WorkerRequest({
    this.id,
    this.userId,
    required this.name,
    required this.email,
    this.phone,
    this.status = 'pending',
    this.createdAt,
    this.approvedAt,
    this.rejectedAt,
    this.approvedBy,
    this.rejectedBy,
    this.rejectionReason,
  });

  // تحويل بيانات من Firestore إلى كائن WorkerRequest
  factory WorkerRequest.fromMap(Map<String, dynamic> map) {
    return WorkerRequest(
      id: map['id'],
      userId: map['userId'] ?? map['uid'],
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      phone: map['phone'],
      status: map['status'] ?? 'pending',
      createdAt: map['createdAt'] != null
          ? (map['createdAt'] as Timestamp).toDate()
          : null,
      approvedAt: map['approvedAt'] != null
          ? (map['approvedAt'] as Timestamp).toDate()
          : null,
      rejectedAt: map['rejectedAt'] != null
          ? (map['rejectedAt'] as Timestamp).toDate()
          : null,
      approvedBy: map['approvedBy'],
      rejectedBy: map['rejectedBy'],
      rejectionReason: map['rejectionReason'],
    );
  }

  // تحويل كائن WorkerRequest إلى Map لإرسالها لFirestore
  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'name': name,
      'email': email,
      'phone': phone,
      'status': status,
      'createdAt': createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
      'approvedAt': approvedAt != null ? Timestamp.fromDate(approvedAt!) : null,
      'rejectedAt': rejectedAt != null ? Timestamp.fromDate(rejectedAt!) : null,
      'approvedBy': approvedBy,
      'rejectedBy': rejectedBy,
      'rejectionReason': rejectionReason,
    };
  }

  // نسخ WorkerRequest مع تغيير بعض الخصائص
  WorkerRequest copyWith({
    String? id,
    String? userId,
    String? name,
    String? email,
    String? phone,
    String? status,
    DateTime? createdAt,
    DateTime? approvedAt,
    DateTime? rejectedAt,
    String? approvedBy,
    String? rejectedBy,
    String? rejectionReason,
  }) {
    return WorkerRequest(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      approvedAt: approvedAt ?? this.approvedAt,
      rejectedAt: rejectedAt ?? this.rejectedAt,
      approvedBy: approvedBy ?? this.approvedBy,
      rejectedBy: rejectedBy ?? this.rejectedBy,
      rejectionReason: rejectionReason ?? this.rejectionReason,
    );
  }

  // التحقق من كون الطلب منتظر
  bool get isPending => status == 'pending';

  // التحقق من كون الطلب موافق عليه
  bool get isApproved => status == 'approved';

  // التحقق من كون الطلب مرفوض
  bool get isRejected => status == 'rejected';

  // الحصول على تاريخ آخر تحديث
  DateTime? get lastUpdatedAt {
    if (isApproved && approvedAt != null) return approvedAt;
    if (isRejected && rejectedAt != null) return rejectedAt;
    return createdAt;
  }

  // الحصول على نص حالة الطلب باللغة العربية
  String get statusText {
    switch (status) {
      case 'pending':
        return 'منتظر';
      case 'approved':
        return 'مقبول';
      case 'rejected':
        return 'مرفوض';
      default:
        return 'غير محدد';
    }
  }

  // الحصول على لون حالة الطلب
  String get statusColor {
    switch (status) {
      case 'pending':
        return 'orange';
      case 'approved':
        return 'green';
      case 'rejected':
        return 'red';
      default:
        return 'grey';
    }
  }

  @override
  String toString() {
    return 'WorkerRequest(id: $id, name: $name, email: $email, status: $status)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is WorkerRequest &&
        other.id == id &&
        other.userId == userId &&
        other.name == name &&
        other.email == email &&
        other.phone == phone &&
        other.status == status;
  }

  @override
  int get hashCode {
    return id.hashCode ^
    userId.hashCode ^
    name.hashCode ^
    email.hashCode ^
    phone.hashCode ^
    status.hashCode;
  }
}