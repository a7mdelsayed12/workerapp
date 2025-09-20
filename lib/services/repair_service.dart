// lib/services/repair_service.dart

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class RepairService with ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // إضافة سجل إصلاح
  Future<void> addRepairRecord(Map<String, dynamic> data) async {
    try {
      await _db.collection('repairs').add(data);
      notifyListeners();
    } catch (e) {
      debugPrint('Error adding repair: $e');
    }
  }

  // جلب كل سجلات الإصلاح
  Stream<QuerySnapshot> getRepairRecordsStream() {
    return _db.collection('repairs').snapshots();
  }

  // تحديث سجل إصلاح
  Future<void> updateRepairRecord(String id, Map<String, dynamic> data) async {
    try {
      await _db.collection('repairs').doc(id).update(data);
      notifyListeners();
    } catch (e) {
      debugPrint('Error updating repair: $e');
    }
  }

  // حذف سجل إصلاح
  Future<void> deleteRepairRecord(String id) async {
    try {
      await _db.collection('repairs').doc(id).delete();
      notifyListeners();
    } catch (e) {
      debugPrint('Error deleting repair: $e');
    }
  }
}
