// services/data_cleanup_helper.dart

import 'package:cloud_firestore/cloud_firestore.dart';

class DataCleanupHelper {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// نقل البيانات من registration_requests إلى users
  static Future<void> migrateRegistrationRequests() async {
    try {
      // الحصول على جميع طلبات التسجيل القديمة
      QuerySnapshot requestsSnapshot = await _firestore
          .collection('registration_requests')
          .get();

      if (requestsSnapshot.docs.isEmpty) {
        print('لا توجد طلبات تسجيل للنقل');
        return;
      }

      WriteBatch batch = _firestore.batch();

      for (DocumentSnapshot doc in requestsSnapshot.docs) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

        // تحويل البيانات للهيكل الجديد
        Map<String, dynamic> newUserData = {
          'employeeId': data['employee_id'] ?? '',
          'name': data['name'] ?? '',
          'email': data['email'] ?? '',
          'phone': data['phone'] ?? '',
          'nationality': data['nationality'] ?? '',
          'profession': data['job_type'] ?? '',
          'role': data['job_type'] ?? '',
          'password': '', // سيحتاج الإدمن لإعادة تعيين كلمة المرور
          'status': data['status'] ?? 'pending',
          'createdAt': data['created_at'] ?? FieldValue.serverTimestamp(),
          'approvedAt': data['approved_at'],
          'approvedBy': data['approved_by'],
          'permissions': null,
        };

        // إضافة للـ users collection
        DocumentReference userRef = _firestore.collection('users').doc(doc.id);
        batch.set(userRef, newUserData);

        // حذف من registration_requests
        batch.delete(doc.reference);
      }

      await batch.commit();
      print('تم نقل ${requestsSnapshot.docs.length} طلب تسجيل بنجاح');

    } catch (e) {
      print('خطأ في نقل البيانات: $e');
      throw e;
    }
  }

  /// حذف collection registration_requests بالكامل
  static Future<void> deleteRegistrationRequestsCollection() async {
    try {
      QuerySnapshot snapshot = await _firestore
          .collection('registration_requests')
          .get();

      if (snapshot.docs.isEmpty) {
        print('Collection registration_requests فارغ بالفعل');
        return;
      }

      WriteBatch batch = _firestore.batch();

      for (DocumentSnapshot doc in snapshot.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();
      print('تم حذف collection registration_requests');

    } catch (e) {
      print('خطأ في حذف collection: $e');
    }
  }

  /// التحقق من وجود بيانات مكررة
  static Future<List<Map<String, dynamic>>> findDuplicateUsers() async {
    try {
      QuerySnapshot snapshot = await _firestore.collection('users').get();

      Map<String, List<DocumentSnapshot>> emailGroups = {};

      // تجميع المستخدمين حسب البريد الإلكتروني
      for (DocumentSnapshot doc in snapshot.docs) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        String email = data['email'] ?? '';

        if (email.isNotEmpty) {
          emailGroups[email] ??= [];
          emailGroups[email]!.add(doc);
        }
      }

      // البحث عن المكررات
      List<Map<String, dynamic>> duplicates = [];

      emailGroups.forEach((email, docs) {
        if (docs.length > 1) {
          duplicates.add({
            'email': email,
            'count': docs.length,
            'documents': docs.map((doc) => {
              'id': doc.id,
              'data': doc.data(),
            }).toList(),
          });
        }
      });

      return duplicates;

    } catch (e) {
      print('خطأ في البحث عن المكررات: $e');
      return [];
    }
  }

  /// إصلاح البيانات المفقودة
  static Future<void> fixMissingFields() async {
    try {
      QuerySnapshot snapshot = await _firestore.collection('users').get();

      WriteBatch batch = _firestore.batch();
      int updatedCount = 0;

      for (DocumentSnapshot doc in snapshot.docs) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        Map<String, dynamic> updates = {};

        // إضافة الحقول المفقودة
        if (!data.containsKey('employeeId') || data['employeeId'] == null) {
          updates['employeeId'] = data['employee_id'] ?? '';
        }

        if (!data.containsKey('profession') || data['profession'] == null) {
          updates['profession'] = data['job_type'] ?? data['jobTitle'] ?? '';
        }

        if (!data.containsKey('role') || data['role'] == null) {
          updates['role'] = data['job_type'] ?? data['jobTitle'] ?? '';
        }

        if (!data.containsKey('phone') || data['phone'] == null) {
          updates['phone'] = data['phoneNumber'] ?? '';
        }

        if (!data.containsKey('permissions') || data['permissions'] == null) {
          updates['permissions'] = {
            'assets': {'view': false, 'edit': false},
            'warehouse': {'dispense': false, 'add': false, 'edit': false},
            'reports': {'view': false}
          };
        }

        if (updates.isNotEmpty) {
          batch.update(doc.reference, updates);
          updatedCount++;
        }
      }

      if (updatedCount > 0) {
        await batch.commit();
        print('تم تحديث $updatedCount مستخدم');
      } else {
        print('لا توجد حقول مفقودة لإصلاحها');
      }

    } catch (e) {
      print('خطأ في إصلاح البيانات: $e');
    }
  }

  /// تشغيل جميع عمليات التنظيف
  static Future<void> runFullCleanup() async {
    print('بدء عملية تنظيف البيانات...');

    try {
      // 1. نقل البيانات من registration_requests
      await migrateRegistrationRequests();

      // 2. إصلاح الحقول المفقودة
      await fixMissingFields();

      // 3. التحقق من المكررات
      List<Map<String, dynamic>> duplicates = await findDuplicateUsers();
      if (duplicates.isNotEmpty) {
        print('تم العثور على ${duplicates.length} مستخدم مكرر');
        for (var duplicate in duplicates) {
          print('بريد إلكتروني مكرر: ${duplicate['email']} (${duplicate['count']} مرات)');
        }
      }

      print('تمت عملية التنظيف بنجاح');

    } catch (e) {
      print('خطأ في عملية التنظيف: $e');
    }
  }
}