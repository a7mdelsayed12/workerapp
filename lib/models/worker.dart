// lib/models/worker.dart

import 'package:cloud_firestore/cloud_firestore.dart';

class Worker {
  final String? id;
  final String uid;
  final String name;
  final String email;
  final String? phone;
  final String status;
  final DateTime? createdAt;

  Worker({
    this.id,
    required this.uid,
    required this.name,
    required this.email,
    this.phone,
    this.status = 'approved',
    this.createdAt,
  });

  // تحويل بيانات من Firestore إلى كائن Worker
  factory Worker.fromMap(Map<String, dynamic> map) {
    return Worker(
      id: map['id'],
      uid: map['uid'] ?? map['userId'] ?? '',
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      phone: map['phone'],
      status: map['status'] ?? 'approved',
      createdAt: map['createdAt'] != null
          ? (map['createdAt'] as Timestamp).toDate()
          : null,
    );
  }

  // تحويل كائن Worker إلى Map لإرسالها لFirestore
  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'phone': phone,
      'status': status,
      'createdAt': createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
    };
  }

  // نسخ Worker مع تغيير بعض الخصائص
  Worker copyWith({
    String? id,
    String? uid,
    String? name,
    String? email,
    String? phone,
    String? status,
    DateTime? createdAt,
  }) {
    return Worker(
      id: id ?? this.id,
      uid: uid ?? this.uid,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  String toString() {
    return 'Worker(id: $id, uid: $uid, name: $name, email: $email, status: $status)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Worker &&
        other.id == id &&
        other.uid == uid &&
        other.name == name &&
        other.email == email &&
        other.phone == phone &&
        other.status == status;
  }

  @override
  int get hashCode {
    return id.hashCode ^
    uid.hashCode ^
    name.hashCode ^
    email.hashCode ^
    phone.hashCode ^
    status.hashCode;
  }
}