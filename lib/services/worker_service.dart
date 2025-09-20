import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/worker.dart';
import '../models/worker_request.dart';

class WorkerService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // إضافة طلب تسجيل عامل جديد
  Future<void> addWorkerRequest(WorkerRequest request) async {
    try {
      User? currentUser = _auth.currentUser;
      if (currentUser == null) throw 'User not authenticated';

      await _db.collection('registration_requests').add({
        ...request.toMap(),
        'userId': currentUser.uid,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

      // إرسال إشعار للأدمن
      await _sendNotificationToAdmin(
        'طلب تسجيل جديد',
        'يوجد طلب تسجيل جديد من ${request.name} يحتاج موافقة',
        currentUser.uid,
      );
    } catch (e) {
      print('Error adding worker request: $e');
      rethrow;
    }
  }

  // جلب كل الطلبات المعلقة (للأدمن)
  Stream<List<WorkerRequest>> getPendingRequests() {
    return _db
        .collection('registration_requests')
        .where('status', isEqualTo: 'pending')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
        .map((doc) => WorkerRequest.fromMap({
      'id': doc.id,
      ...doc.data(),
    }))
        .toList());
  }

  // موافقة على طلب التسجيل
  Future<void> approveRequest(String docId, Map<String, dynamic> workerData) async {
    try {
      // إضافة العامل لـ collection العمال المسجلين
      await _db.collection('users').add({
        ...workerData,
        'status': 'approved',
        'createdAt': FieldValue.serverTimestamp(),
      });

      // تحديث حالة الطلب إلى موافق عليه
      await _db.collection('registration_requests').doc(docId).update({
        'status': 'approved',
        'approvedAt': FieldValue.serverTimestamp(),
        'approvedBy': _auth.currentUser?.uid,
      });

      // إشعار للعامل بالموافقة
      await _sendNotificationToWorker(
        workerData['userId'],
        'تم قبول طلبك',
        'تم قبول طلب التسجيل الخاص بك. يمكنك الآن استخدام التطبيق.',
      );
    } catch (e) {
      print('Error approving request: $e');
      rethrow;
    }
  }

  // رفض طلب التسجيل
  Future<void> rejectRequest(String docId, String userId, String reason) async {
    try {
      await _db.collection('registration_requests').doc(docId).update({
        'status': 'rejected',
        'rejectedAt': FieldValue.serverTimestamp(),
        'rejectedBy': _auth.currentUser?.uid,
        'rejectionReason': reason,
      });

      // إشعار للعامل بالرفض
      await _sendNotificationToWorker(
        userId,
        'تم رفض طلبك',
        'تم رفض طلب التسجيل الخاص بك. السبب: $reason',
      );
    } catch (e) {
      print('Error rejecting request: $e');
      rethrow;
    }
  }

  // تحديث حالة الطلب (deprecated - استخدم approveRequest أو rejectRequest)
  @Deprecated('Use approveRequest() or rejectRequest() instead')
  Future<void> updateRequestStatus(String docId, String status) async {
    if (status == 'approved') {
      final doc = await _db.collection('registration_requests').doc(docId).get();
      final data = doc.data();
      if (data != null) {
        await approveRequest(docId, data);
      }
    } else if (status == 'rejected') {
      final doc = await _db.collection('registration_requests').doc(docId).get();
      final data = doc.data();
      if (data != null) {
        await rejectRequest(docId, data['userId'], 'غير محدد');
      }
    }
  }

  // جلب كل العمال المعتمدين
  Stream<List<Worker>> getWorkers() {
    return _db
        .collection('users')
        .where('status', isEqualTo: 'approved')
        .snapshots()
        .map((snapshot) => snapshot.docs
        .map((doc) => Worker.fromMap({
      'id': doc.id,
      ...doc.data(),
    }))
        .toList());
  }

  // جلب حالة طلب التسجيل لعامل معين
  Future<Map<String, dynamic>?> getWorkerRegistrationStatus(String userId) async {
    try {
      QuerySnapshot requests = await _db
          .collection('registration_requests')
          .where('userId', isEqualTo: userId)
          .orderBy('createdAt', descending: true)
          .limit(1)
          .get();

      if (requests.docs.isNotEmpty) {
        return {
          'id': requests.docs.first.id,
          ...requests.docs.first.data() as Map<String, dynamic>
        };
      }
      return null;
    } catch (e) {
      print('Error getting worker registration status: $e');
      return null;
    }
  }

  // إرسال إشعار للأدمن
  Future<void> _sendNotificationToAdmin(String title, String message, String userId) async {
    try {
      await _db.collection('notifications').add({
        'title': title,
        'message': message,
        'type': 'registration_request',
        'userId': userId,
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error sending notification to admin: $e');
    }
  }

  // إرسال إشعار للعامل
  Future<void> _sendNotificationToWorker(String userId, String title, String message) async {
    try {
      await _db.collection('notifications').add({
        'title': title,
        'message': message,
        'type': 'registration_response',
        'targetUserId': userId,
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error sending notification to worker: $e');
    }
  }

  // جلب إشعارات الأدمن
  Stream<QuerySnapshot> getAdminNotificationsStream() {
    return _db
        .collection('notifications')
        .where('type', isEqualTo: 'registration_request')
        .where('isRead', isEqualTo: false)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // جلب إشعارات العامل
  Stream<QuerySnapshot> getWorkerNotificationsStream(String userId) {
    return _db
        .collection('notifications')
        .where('targetUserId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  // تحديد الإشعار كمقروء
  Future<void> markNotificationAsRead(String notificationId) async {
    try {
      await _db.collection('notifications').doc(notificationId).update({
        'isRead': true,
      });
    } catch (e) {
      print('Error marking notification as read: $e');
    }
  }

  // التحقق من كون المستخدم أدمن
  Future<bool> isUserAdmin(String userId) async {
    try {
      DocumentSnapshot adminDoc = await _db.collection('admins').doc(userId).get();
      return adminDoc.exists;
    } catch (e) {
      print('Error checking admin status: $e');
      return false;
    }
  }
}