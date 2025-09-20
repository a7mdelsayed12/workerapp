import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class RegisterScreen extends StatefulWidget {
  @override
  _RegisterScreenState createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _employeeIdController = TextEditingController();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _phoneController = TextEditingController();

  String _selectedJobType = '';
  String _selectedNationality = '';
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final List<String> _jobTypes = [
    'مدير منطقة', 'مدير مشروع', 'مهندس', 'محاسب', 'مشتريات',
    'أمين المستودع', 'مشرف', 'مراقب', 'ميكانيكي', 'سباك', 'سائق', 'عامل',
  ];

  final List<String> _nationalities = [
    'سعودي','مصري','بنجلاديش','هندي','فلبيني','باكستاني','نيبالي'
  ];

  Future<void> _handleRegister() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      // إنشاء حساب Firebase Auth
      UserCredential userCredential = await _auth.createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      // إرسال تحقق البريد الإلكتروني
      await userCredential.user!.sendEmailVerification();

      // حفظ الطلب في requests collection
      await _firestore.collection('requests').doc(userCredential.user!.uid).set({
        'employeeId': _employeeIdController.text.trim(),
        'name': _nameController.text.trim(),
        'email': _emailController.text.trim(),
        'phone': _phoneController.text.trim(),
        'nationality': _selectedNationality,
        'profession': _selectedJobType,
        'role': _selectedJobType,
        'status': 'pending',
        'requestDate': FieldValue.serverTimestamp(),
        'description': 'طلب تسجيل جديد',
      });

      // تسجيل خروج المستخدم
      await _auth.signOut();

      // عرض رسالة نجاح
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تم إرسال طلب التسجيل بنجاح!'),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 4),
        ),
      );

      Navigator.pop(context);

    } on FirebaseAuthException catch (e) {
      String message;
      switch (e.code) {
        case 'weak-password':
          message = 'كلمة المرور ضعيفة جداً';
          break;
        case 'email-already-in-use':
          message = 'هذا البريد الإلكتروني مستخدم مسبقاً';
          break;
        case 'invalid-email':
          message = 'البريد الإلكتروني غير صحيح';
          break;
        default:
          message = 'خطأ في التسجيل: ${e.message}';
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.red,
        ),
      );
    } catch (error) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('خطأ: $error'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, size: 20),
      labelStyle: TextStyle(fontSize: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: Colors.grey.shade400, width: 1),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: Colors.grey.shade300, width: 1),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: Colors.orange, width: 1.2),
      ),
      contentPadding: EdgeInsets.symmetric(vertical: 10, horizontal: 10),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: Text('طلب تسجيل جديد'),
        backgroundColor: Colors.orange[600],
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: Colors.orange[600]))
          : SingleChildScrollView(
        padding: EdgeInsets.all(12),
        child: Card(
          elevation: 5,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(Icons.person_add,
                      size: 60, color: Colors.orange[600]),
                  SizedBox(height: 8),
                  Text(
                    'طلب انضمام للنظام',
                    style: TextStyle(
                        fontSize: 20, fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 4),
                  Text(
                    'سيتم مراجعة طلبك من قبل الإدارة',
                    style:
                    TextStyle(color: Colors.grey[600], fontSize: 13),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 16),

                  // الرقم الوظيفي
                  Directionality(
                    textDirection: TextDirection.rtl,
                    child: TextFormField(
                      controller: _employeeIdController,
                      textAlign: TextAlign.right,
                      decoration:
                      _inputDecoration('الرقم الوظيفي', Icons.badge),
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'أدخل الرقم الوظيفي';
                        if (v.length < 4) return 'يجب أن يكون 4 أرقام على الأقل';
                        return null;
                      },
                    ),
                  ),
                  SizedBox(height: 10),

                  // الاسم الكامل
                  Directionality(
                    textDirection: TextDirection.rtl,
                    child: TextFormField(
                      controller: _nameController,
                      textAlign: TextAlign.right,
                      decoration:
                      _inputDecoration('الاسم الكامل', Icons.person),
                      validator: (v) =>
                      v == null || v.isEmpty ? 'أدخل الاسم الكامل' : null,
                    ),
                  ),
                  SizedBox(height: 10),

                  // البريد الإلكتروني
                  Directionality(
                    textDirection: TextDirection.rtl,
                    child: TextFormField(
                      controller: _emailController,
                      textAlign: TextAlign.right,
                      keyboardType: TextInputType.emailAddress,
                      decoration:
                      _inputDecoration('البريد الإلكتروني', Icons.email),
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'أدخل البريد الإلكتروني';
                        if (!v.contains('@')) return 'بريد غير صحيح';
                        return null;
                      },
                    ),
                  ),
                  SizedBox(height: 10),

                  // رقم الهاتف
                  Directionality(
                    textDirection: TextDirection.rtl,
                    child: TextFormField(
                      controller: _phoneController,
                      textAlign: TextAlign.right,
                      keyboardType: TextInputType.phone,
                      decoration:
                      _inputDecoration('رقم الهاتف', Icons.phone),
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'أدخل رقم الهاتف';
                        if (!v.startsWith('05')) return 'يجب أن يبدأ بـ 05';
                        if (v.length < 10) return 'رقم غير صحيح';
                        return null;
                      },
                    ),
                  ),
                  SizedBox(height: 10),

                  // الجنسية
                  Directionality(
                    textDirection: TextDirection.rtl,
                    child: DropdownButtonFormField<String>(
                      value: _selectedNationality.isEmpty ? null : _selectedNationality,
                      decoration: _inputDecoration('الجنسية', Icons.flag),
                      items: _nationalities
                          .map((n) => DropdownMenuItem(
                        value: n,
                        child: Text(n, style: TextStyle(fontSize: 14)),
                      ))
                          .toList(),
                      onChanged: (v) =>
                          setState(() => _selectedNationality = v ?? ''),
                      validator: (v) =>
                      v == null || v.isEmpty ? 'اختر الجنسية' : null,
                    ),
                  ),
                  SizedBox(height: 10),

                  // المسمى الوظيفي
                  Directionality(
                    textDirection: TextDirection.rtl,
                    child: DropdownButtonFormField<String>(
                      value: _selectedJobType.isEmpty ? null : _selectedJobType,
                      decoration:
                      _inputDecoration('المسمى الوظيفي', Icons.work),
                      items: _jobTypes
                          .map((jobType) => DropdownMenuItem(
                        value: jobType,
                        child: Text(jobType, style: TextStyle(fontSize: 14)),
                      ))
                          .toList(),
                      onChanged: (v) =>
                          setState(() => _selectedJobType = v ?? ''),
                      validator: (v) =>
                      v == null || v.isEmpty ? 'اختر المسمى' : null,
                    ),
                  ),
                  SizedBox(height: 10),

                  // كلمة المرور
                  Directionality(
                    textDirection: TextDirection.rtl,
                    child: TextFormField(
                      controller: _passwordController,
                      textAlign: TextAlign.right,
                      obscureText: _obscurePassword,
                      decoration: _inputDecoration('كلمة المرور', Icons.lock).copyWith(
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility
                                : Icons.visibility_off,
                            size: 20,
                          ),
                          onPressed: () => setState(
                                  () => _obscurePassword = !_obscurePassword),
                        ),
                      ),
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'أدخل كلمة المرور';
                        if (v.length < 6) return 'يجب أن تكون 6 أحرف على الأقل';
                        return null;
                      },
                    ),
                  ),
                  SizedBox(height: 10),

                  // تأكيد كلمة المرور
                  Directionality(
                    textDirection: TextDirection.rtl,
                    child: TextFormField(
                      controller: _confirmPasswordController,
                      textAlign: TextAlign.right,
                      obscureText: _obscureConfirmPassword,
                      decoration:
                      _inputDecoration('تأكيد كلمة المرور', Icons.lock_outline)
                          .copyWith(
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscureConfirmPassword
                                ? Icons.visibility
                                : Icons.visibility_off,
                            size: 20,
                          ),
                          onPressed: () => setState(() =>
                          _obscureConfirmPassword =
                          !_obscureConfirmPassword),
                        ),
                      ),
                      validator: (v) {
                        if (v == null || v.isEmpty)
                          return 'أدخل تأكيد كلمة المرور';
                        if (v != _passwordController.text)
                          return 'كلمة المرور غير متطابقة';
                        return null;
                      },
                    ),
                  ),
                  SizedBox(height: 18),

                  // زر الإرسال
                  SizedBox(
                    width: double.infinity,
                    height: 45,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _handleRegister,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange[600],
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8)),
                      ),
                      child: _isLoading
                          ? CircularProgressIndicator(color: Colors.white, strokeWidth: 2)
                          : Text('إرسال طلب التسجيل',
                          style: TextStyle(fontSize: 15)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _employeeIdController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _phoneController.dispose();
    super.dispose();
  }
}