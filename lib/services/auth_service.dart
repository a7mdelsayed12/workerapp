// services/auth_service.dart

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthService extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  User? _currentFirebaseUser;
  Map<String, dynamic>? _currentUserData;
  Map<String, Map<String, bool>>? _userPermissions;
  bool _isLoading = false;

  // Getters
  User? get currentUser => _currentFirebaseUser;
  Map<String, dynamic>? get currentUserData => _currentUserData;
  bool get isLoading => _isLoading;
  bool get isLoggedIn => _currentFirebaseUser != null && _currentUserData != null;
  Map<String, Map<String, bool>>? get userPermissions => _userPermissions;

  AuthService() {
    _auth.authStateChanges().listen(_onAuthStateChanged);
  }

  Future<void> _onAuthStateChanged(User? user) async {
    _currentFirebaseUser = user;
    if (user != null) {
      await _loadUserData();
    } else {
      _currentUserData = null;
      _userPermissions = null;
    }
    notifyListeners();
  }

  // تحميل بيانات المستخدم - بدون فهرس مركب
  Future<void> _loadUserData() async {
    if (_currentFirebaseUser == null) return;

    try {
      // استعلام بسيط فقط بالإيميل
      QuerySnapshot userQuery = await _firestore
          .collection('users')
          .where('email', isEqualTo: _currentFirebaseUser!.email)
          .get();

      if (userQuery.docs.isNotEmpty) {
        // البحث في النتائج عن المستخدم المعتمد
        DocumentSnapshot? approvedUserDoc;

        for (var doc in userQuery.docs) {
          Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
          if (data['status'] == 'approved') {
            approvedUserDoc = doc;
            break;
          }
        }

        if (approvedUserDoc != null) {
          _currentUserData = approvedUserDoc.data() as Map<String, dynamic>;
          _currentUserData!['id'] = approvedUserDoc.id;

          // تحميل الصلاحيات
          if (_currentUserData!['permissions'] != null) {
            _userPermissions = Map<String, Map<String, bool>>.from(
              _currentUserData!['permissions'].map((key, value) => MapEntry(
                key,
                Map<String, bool>.from(value),
              )),
            );
          } else {
            _userPermissions = _getDefaultPermissions();
          }

          print('تم تحميل بيانات المستخدم: ${_currentUserData!['name']}');
        } else {
          print('المستخدم غير معتمد');
          _currentUserData = null;
          _userPermissions = null;
        }
      } else {
        print('المستخدم غير موجود');
        _currentUserData = null;
        _userPermissions = null;
      }
    } catch (e) {
      print('خطأ في تحميل بيانات المستخدم: $e');
      _currentUserData = null;
      _userPermissions = null;
    }
    notifyListeners();
  }

  // صلاحيات افتراضية
  Map<String, Map<String, bool>> _getDefaultPermissions() {
    return {
      'assets': {'view': false, 'edit': false},
      'warehouse': {'dispense': false, 'add': false, 'edit': false},
      'reports': {'view': false}
    };
  }

  // فحص صلاحية معينة
  Future<bool> hasPermission(String module, String action) async {
    if (_userPermissions == null) {
      await _loadUserData();
    }

    if (_userPermissions == null) return false;

    try {
      bool hasPermission = _userPermissions![module]?[action] ?? false;
      print('فحص صلاحية $module.$action: $hasPermission');
      return hasPermission;
    } catch (e) {
      print('خطأ في فحص الصلاحية: $e');
      return false;
    }
  }

  // تسجيل الدخول مع فحص الحالة - بدون فهرس مركب
// تطبيق العمالة - auth_service.dart المُصحح

  Future<Map<String, dynamic>> loginWithStatusCheck(String email, String password) async {
    try {
      _isLoading = true;
      notifyListeners();

      // 1. أولاً فحص إذا كان الطلب ما زال في registration_requests
      QuerySnapshot requestQuery = await _firestore
          .collection('registration_requests')
          .where('email', isEqualTo: email.trim())
          .get();

      if (requestQuery.docs.isNotEmpty) {
        // الطلب ما زال في المراجعة
        DocumentSnapshot requestDoc = requestQuery.docs.first;
        Map<String, dynamic> requestData = requestDoc.data() as Map<String, dynamic>;
        String status = requestData['status'] ?? 'pending';

        if (status == 'pending') {
          return {
            'success': false,
            'status': 'pending',
            'message': 'طلبك قيد المراجعة من قبل الإدارة'
          };
        } else if (status == 'rejected') {
          return {
            'success': false,
            'status': 'rejected',
            'message': 'تم رفض طلبك من قبل الإدارة'
          };
        }
      }

      // 2. البحث في users للمستخدمين المعتمدين
      QuerySnapshot userQuery = await _firestore
          .collection('users')
          .where('email', isEqualTo: email.trim())
          .get();

      if (userQuery.docs.isEmpty) {
        return {
          'success': false,
          'status': 'not_found',
          'message': 'لم يتم العثور على حساب بهذا البريد الإلكتروني'
        };
      }

      // البحث عن المستخدم المعتمد
      DocumentSnapshot? approvedUserDoc;
      for (var doc in userQuery.docs) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        if (data['status'] == 'approved') {
          approvedUserDoc = doc;
          break;
        }
      }

      if (approvedUserDoc == null) {
        return {
          'success': false,
          'status': 'not_approved',
          'message': 'حسابك لم يتم اعتماده بعد'
        };
      }

      // 3. تسجيل الدخول في Firebase Auth
      UserCredential result = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (result.user != null) {
        _currentFirebaseUser = result.user;
        await _loadUserData();

        if (_currentUserData == null) {
          await signOut();
          return {
            'success': false,
            'status': 'not_approved',
            'message': 'حسابك لم يتم اعتماده بعد'
          };
        }

        // حفظ بيانات تسجيل الدخول
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('userEmail', email);
        await prefs.setBool('rememberMe', true);

        return {
          'success': true,
          'status': 'approved',
          'message': 'تم تسجيل الدخول بنجاح'
        };
      }

      return {
        'success': false,
        'status': 'auth_failed',
        'message': 'فشل في تسجيل الدخول'
      };

    } on FirebaseAuthException catch (e) {
      String message;
      String status = 'auth_error';

      switch (e.code) {
        case 'user-not-found':
          message = 'لم يتم العثور على المستخدم';
          status = 'not_found';
          break;
        case 'wrong-password':
          message = 'كلمة المرور غير صحيحة';
          break;
        case 'invalid-email':
          message = 'البريد الإلكتروني غير صحيح';
          break;
        case 'user-disabled':
          message = 'تم إيقاف هذا الحساب';
          status = 'disabled';
          break;
        default:
          message = 'خطأ في تسجيل الدخول: ${e.message}';
      }
      return {
        'success': false,
        'status': status,
        'message': message
      };
    } catch (e) {
      return {
        'success': false,
        'status': 'unknown_error',
        'message': 'خطأ غير متوقع: $e'
      };
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // تسجيل الخروج
  Future<void> logout() async {
    try {
      await _auth.signOut();
      _currentFirebaseUser = null;
      _currentUserData = null;
      _userPermissions = null;

      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('userEmail');
      await prefs.setBool('rememberMe', false);

      notifyListeners();
      print('تم تسجيل الخروج');
    } catch (e) {
      print('خطأ في تسجيل الخروج: $e');
    }
  }

  Future<void> signOut() async {
    await logout();
  }

  Future<void> refreshPermissions() async {
    await _loadUserData();
  }

  Future<Map<String, Map<String, bool>>?> getCurrentUserPermissions() async {
    if (_userPermissions == null) {
      await _loadUserData();
    }
    return _userPermissions;
  }

  Future<bool> isUserActive() async {
    if (_currentUserData == null) return false;
    return _currentUserData!['status'] == 'approved';
  }

  Future<Map<String, dynamic>?> getUserData() async {
    return _currentUserData;
  }

  Future<void> loadRememberedUser() async {
    final prefs = await SharedPreferences.getInstance();
    final rememberMe = prefs.getBool('rememberMe') ?? false;

    if (rememberMe && _auth.currentUser != null) {
      _currentFirebaseUser = _auth.currentUser;
      await _loadUserData();
    }
  }
}