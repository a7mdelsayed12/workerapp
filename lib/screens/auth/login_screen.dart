import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import 'register_screen.dart';
import '../home_screen.dart';
import '../../services/auth_service.dart';

class LoginScreen extends StatefulWidget {
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _rememberMe = false;
  List<String> _loginHistory = [];

  @override
  void initState() {
    super.initState();
    _loadCredentials();
    _loadLoginHistory();
  }

  Future<void> _loadCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    final savedEmail = prefs.getString('userEmail') ?? '';
    final savedPass = prefs.getString('userPassword') ?? '';
    final remember = prefs.getBool('rememberMe') ?? false;
    if (remember) {
      emailController.text = savedEmail;
      passwordController.text = savedPass;
      setState(() => _rememberMe = true);
    }
  }

  Future<void> _loadLoginHistory() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _loginHistory = prefs.getStringList('loginHistory') ?? [];
    });
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      String email = emailController.text.trim();
      String password = passwordController.text;

      // استخدام AuthService للتحقق من حالة العامل
      final authService = Provider.of<AuthService>(context, listen: false);
      Map<String, dynamic> loginResult = await authService.loginWithStatusCheck(email, password);

      if (loginResult['success'] == true) {
        // نجح تسجيل الدخول
        await _saveToLoginHistory();
        await _saveCredentials(true);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white),
                SizedBox(width: 8),
                Text(loginResult['message'] ?? 'تم تسجيل الدخول بنجاح'),
              ],
            ),
            backgroundColor: Colors.green,
          ),
        );

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => HomeScreen()),
        );

      } else {
        // فشل تسجيل الدخول أو العامل غير مقبول
        await _saveCredentials(false);

        String status = loginResult['status'] ?? 'error';
        String errorMessage = loginResult['message'] ?? 'حدث خطأ في التسجيل';

        // تحديد نوع التنبيه حسب حالة العامل
        Color backgroundColor;
        IconData icon;
        String actionButtonText = 'موافق';
        VoidCallback? actionCallback;

        switch (status) {
          case 'pending':
            backgroundColor = Colors.orange;
            icon = Icons.hourglass_empty;
            break;
          case 'rejected':
            backgroundColor = Colors.red;
            icon = Icons.block;
            actionButtonText = 'تسجيل جديد';
            actionCallback = () {
              Navigator.of(context).pop();
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => RegisterScreen()),
              );
            };
            break;
          case 'not_found':
            backgroundColor = Colors.blue;
            icon = Icons.person_add;
            actionButtonText = 'التسجيل الآن';
            actionCallback = () {
              Navigator.of(context).pop();
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => RegisterScreen()),
              );
            };
            break;
          default:
            backgroundColor = Colors.red;
            icon = Icons.error;
        }

        // عرض dialog مع تفاصيل الحالة
        _showStatusDialog(
          message: errorMessage,
          status: status,
          backgroundColor: backgroundColor,
          icon: icon,
          actionButtonText: actionButtonText,
          actionCallback: actionCallback,
        );
      }

    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('حدث خطأ غير متوقع: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showStatusDialog({
    required String message,
    required String status,
    required Color backgroundColor,
    required IconData icon,
    String actionButtonText = 'موافق',
    VoidCallback? actionCallback,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Container(
                padding: EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: backgroundColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: backgroundColor, size: 24),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  _getStatusTitle(status),
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                message,
                style: TextStyle(fontSize: 16),
              ),
              if (status == 'pending') ...[
                SizedBox(height: 16),
                Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.orange.withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info, color: Colors.orange, size: 20),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'سيتم إشعارك فور الموافقة على طلبك',
                          style: TextStyle(color: Colors.orange[800]),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (status == 'not_found') ...[
                SizedBox(height: 16),
                Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.blue.withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.lightbulb, color: Colors.blue, size: 20),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'يمكنك التسجيل كعامل جديد من خلال زر "التسجيل"',
                          style: TextStyle(color: Colors.blue[800]),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (status == 'rejected') ...[
                SizedBox(height: 16),
                Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.red.withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.support_agent, color: Colors.red, size: 20),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'يمكنك التواصل مع الإدارة لمعرفة أسباب الرفض',
                          style: TextStyle(color: Colors.red[800]),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          actions: [
            if (actionCallback != null)
              TextButton(
                onPressed: actionCallback,
                child: Text(actionButtonText),
              ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              style: ElevatedButton.styleFrom(
                backgroundColor: backgroundColor,
                foregroundColor: Colors.white,
              ),
              child: Text(actionCallback != null ? 'إغلاق' : actionButtonText),
            ),
          ],
        );
      },
    );
  }

  String _getStatusTitle(String status) {
    switch (status) {
      case 'pending':
        return 'طلب قيد المراجعة';
      case 'rejected':
        return 'طلب مرفوض';
      case 'not_found':
        return 'حساب غير موجود';
      default:
        return 'خطأ في تسجيل الدخول';
    }
  }

  Future<void> _saveCredentials(bool success) async {
    final prefs = await SharedPreferences.getInstance();
    if (_rememberMe && success) {
      await prefs.setString('userEmail', emailController.text.trim());
      await prefs.setString('userPassword', passwordController.text);
      await prefs.setBool('rememberMe', true);
    } else {
      await prefs.remove('userEmail');
      await prefs.remove('userPassword');
      await prefs.setBool('rememberMe', false);
    }
  }

  Future<void> _saveToLoginHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final history = prefs.getStringList('loginHistory') ?? [];
    final entry = '${emailController.text.trim()}:${passwordController.text}';
    if (!history.contains(entry)) {
      history.add(entry);
      await prefs.setStringList('loginHistory', history);
      setState(() => _loginHistory = history);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Text('تسجيل الدخول'),
        backgroundColor: Colors.orange[600],
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(24),
          child: Card(
            elevation: 8,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.work, size: 80, color: Colors.orange[600]),
                    SizedBox(height: 16),
                    Text('تطبيق العامل',
                        style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                    SizedBox(height: 8),
                    Text('سجل دخولك باستخدام البريد الإلكتروني',
                        style: TextStyle(color: Colors.grey[600])),
                    SizedBox(height: 32),

                    Directionality(
                      textDirection: TextDirection.rtl,
                      child: TextFormField(
                        controller: emailController,
                        keyboardType: TextInputType.emailAddress,
                        textAlign: TextAlign.right,
                        decoration: InputDecoration(
                          labelText: 'البريد الإلكتروني',
                          prefixIcon: Icon(Icons.email),
                          suffixIcon: _loginHistory.isEmpty ? null :
                          PopupMenuButton<String>(
                            icon: Icon(Icons.arrow_drop_down),
                            onSelected: (entry) {
                              final parts = entry.split(':');
                              emailController.text = parts[0];
                              passwordController.text = parts[1];
                            },
                            itemBuilder: (_) => _loginHistory.reversed.map((entry) {
                              final parts = entry.split(':');
                              return PopupMenuItem<String>(
                                value: entry,
                                child: Text(parts[0]),
                              );
                            }).toList(),
                          ),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: Colors.orange[600]!, width: 2),
                          ),
                          filled: true,
                          fillColor: Colors.grey[50],
                        ),
                        validator: (v) {
                          if (v == null || v.isEmpty) {
                            return 'يرجى إدخال البريد الإلكتروني';
                          }
                          if (!v.contains('@') || !v.contains('.')) {
                            return 'صيغة البريد الإلكتروني غير صحيحة';
                          }
                          if (v.length < 5 || v.length > 50) {
                            return 'يجب أن يكون البريد بين 5 و 50 حرف';
                          }
                          return null;
                        },
                      ),
                    ),
                    SizedBox(height: 16),

                    Directionality(
                      textDirection: TextDirection.rtl,
                      child: TextFormField(
                        controller: passwordController,
                        obscureText: _obscurePassword,
                        textAlign: TextAlign.right,
                        decoration: InputDecoration(
                          labelText: 'كلمة المرور',
                          prefixIcon: Icon(Icons.lock),
                          suffixIcon: IconButton(
                            icon: Icon(_obscurePassword ? Icons.visibility : Icons.visibility_off),
                            onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                          ),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: Colors.orange[600]!, width: 2),
                          ),
                          filled: true,
                          fillColor: Colors.grey[50],
                        ),
                        validator: (v) => (v == null || v.isEmpty) ? 'يرجى إدخال كلمة المرور'
                            : v.length < 6 ? 'كلمة المرور قصيرة جداً' : null,
                      ),
                    ),
                    SizedBox(height: 16),

                    Directionality(
                      textDirection: TextDirection.rtl,
                      child: CheckboxListTile(
                        title: Text('تذكرني'),
                        value: _rememberMe,
                        onChanged: (v) => setState(() => _rememberMe = v ?? false),
                        controlAffinity: ListTileControlAffinity.leading,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                    SizedBox(height: 24),

                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: _isLoading
                          ? Center(child: CircularProgressIndicator(color: Colors.orange[600]))
                          : ElevatedButton(
                        onPressed: _handleLogin,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.orange[600],
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: Text('دخول', style: TextStyle(fontSize: 16)),
                      ),
                    ),
                    SizedBox(height: 16),
                    TextButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => RegisterScreen()),
                      ),
                      child: Text('ليس لديك حساب؟ سجل حساب جديد',
                          style: TextStyle(color: Colors.orange[600])),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }
}