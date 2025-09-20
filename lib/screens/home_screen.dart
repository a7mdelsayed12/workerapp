import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/auth_service.dart';
import 'worker/assets_screen.dart';

class HomeScreen extends StatefulWidget {
  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Map<String, Map<String, bool>>? userPermissions;
  bool isLoading = true;
  String userName = '';

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      final user = authService.currentUser;

      if (user != null) {
        setState(() {
          userName = user.email?.split('@')[0] ?? 'مستخدم';
        });

        // جلب صلاحيات المستخدم
        final permissions = await authService.getCurrentUserPermissions();
        setState(() {
          userPermissions = permissions;
          isLoading = false;
        });
      }
    } catch (e) {
      print('خطأ في تحميل بيانات المستخدم: $e');
      setState(() {
        isLoading = false;
      });
    }
  }

  bool hasPermission(String category, String permission) {
    return userPermissions?[category]?[permission] ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('لوحة التحكم'),
        backgroundColor: Colors.orange[600],
        foregroundColor: Colors.white,
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) async {
              if (value == 'logout') {
                await _logout();
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.logout, color: Colors.red),
                    SizedBox(width: 8),
                    Text('تسجيل الخروج'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: isLoading
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: Colors.orange[600]),
            SizedBox(height: 16),
            Text('جاري تحميل الصلاحيات...'),
          ],
        ),
      )
          : RefreshIndicator(
        onRefresh: _loadUserData,
        child: SingleChildScrollView(
          physics: AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Welcome Card
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.orange[400]!, Colors.orange[600]!],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.orange.withOpacity(0.3),
                      spreadRadius: 2,
                      blurRadius: 8,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 25,
                          backgroundColor: Colors.white.withOpacity(0.2),
                          child: Icon(
                            Icons.person,
                            color: Colors.white,
                            size: 30,
                          ),
                        ),
                        SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'مرحباً $userName',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'اختر من الخدمات المتاحة لك',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.9),
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              SizedBox(height: 24),

              // Services Grid
              Text(
                'الخدمات المتاحة',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[800],
                ),
              ),
              SizedBox(height: 16),

              _buildServicesGrid(),

              SizedBox(height: 24),

              // Permissions Summary
              if (userPermissions != null) _buildPermissionsSummary(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildServicesGrid() {
    List<Widget> availableServices = [];

    // الأصول
    if (hasPermission('assets', 'view') || hasPermission('assets', 'edit')) {
      availableServices.add(_buildServiceCard(
        title: 'الأصول',
        subtitle: hasPermission('assets', 'edit')
            ? 'عرض وتعديل الأصول'
            : 'عرض الأصول فقط',
        icon: Icons.business_center,
        color: Colors.blue,
        onTap: () => _navigateToAssets(),
      ));
    }

    // المستودعات
    if (hasPermission('warehouse', 'dispense') ||
        hasPermission('warehouse', 'add') ||
        hasPermission('warehouse', 'edit')) {
      List<String> warehousePermissions = [];
      if (hasPermission('warehouse', 'dispense')) warehousePermissions.add('صرف');
      if (hasPermission('warehouse', 'add')) warehousePermissions.add('إضافة');
      if (hasPermission('warehouse', 'edit')) warehousePermissions.add('تعديل');

      availableServices.add(_buildServiceCard(
        title: 'المستودعات',
        subtitle: warehousePermissions.join(', '),
        icon: Icons.warehouse,
        color: Colors.green,
        onTap: () => _navigateToWarehouse(),
      ));
    }

    // التقارير
    if (hasPermission('reports', 'view')) {
      availableServices.add(_buildServiceCard(
        title: 'التقارير',
        subtitle: 'عرض التقارير والإحصائيات',
        icon: Icons.analytics,
        color: Colors.purple,
        onTap: () => _navigateToReports(),
      ));
    }

    // إذا لم توجد صلاحيات
    if (availableServices.isEmpty) {
      return Container(
        padding: EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey[300]!),
        ),
        child: Column(
          children: [
            Icon(Icons.lock, size: 64, color: Colors.grey[400]),
            SizedBox(height: 16),
            Text(
              'لا توجد صلاحيات متاحة',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey[600],
              ),
            ),
            SizedBox(height: 8),
            Text(
              'يرجى التواصل مع الإدارة لتفعيل صلاحياتك',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[600]),
            ),
          ],
        ),
      );
    }

    return GridView.count(
      shrinkWrap: true,
      physics: NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.1,
      children: availableServices,
    );
  }

  Widget _buildServiceCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(0.1),
              spreadRadius: 2,
              blurRadius: 8,
              offset: Offset(0, 4),
            ),
          ],
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 32, color: color),
              ),
              SizedBox(height: 12),
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[800],
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 4),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPermissionsSummary() {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.info_outline, color: Colors.grey[600]),
              SizedBox(width: 8),
              Text(
                'ملخص صلاحياتك',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[700],
                ),
              ),
            ],
          ),
          SizedBox(height: 12),
          _buildPermissionRow('الأصول', 'assets'),
          _buildPermissionRow('المستودعات', 'warehouse'),
          _buildPermissionRow('التقارير', 'reports'),
        ],
      ),
    );
  }

  Widget _buildPermissionRow(String categoryName, String category) {
    final permissions = userPermissions?[category] ?? {};
    final hasAnyPermission = permissions.values.any((value) => value == true);

    if (!hasAnyPermission) {
      return SizedBox.shrink();
    }

    List<String> enabledPermissions = [];
    permissions.forEach((key, value) {
      if (value == true) {
        switch (key) {
          case 'view':
            enabledPermissions.add('عرض');
            break;
          case 'edit':
            enabledPermissions.add('تعديل');
            break;
          case 'dispense':
            enabledPermissions.add('صرف');
            break;
          case 'add':
            enabledPermissions.add('إضافة');
            break;
        }
      }
    });

    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text(
            '$categoryName: ',
            style: TextStyle(fontWeight: FontWeight.w500),
          ),
          Expanded(
            child: Text(
              enabledPermissions.join(', '),
              style: TextStyle(color: Colors.green[700]),
            ),
          ),
        ],
      ),
    );
  }


  void _navigateToAssets() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => WorkerAssetsScreen()),
    );
  }

  void _navigateToWarehouse() {
    // هنا تضيف التنقل لصفحة المستودعات
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('سيتم إضافة صفحة المستودعات قريباً')),
    );
  }

  void _navigateToReports() {
    // هنا تضيف التنقل لصفحة التقارير
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('سيتم إضافة صفحة التقارير قريباً')),
    );
  }

  Future<void> _logout() async {
    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      await authService.logout();

      Navigator.of(context).pushReplacementNamed('/login');
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('خطأ في تسجيل الخروج'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}