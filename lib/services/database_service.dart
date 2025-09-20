import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/auth_service.dart';

class WorkerAssetsScreen extends StatefulWidget {
  const WorkerAssetsScreen({Key? key}) : super(key: key);

  @override
  _WorkerAssetsScreenState createState() => _WorkerAssetsScreenState();
}

class _WorkerAssetsScreenState extends State<WorkerAssetsScreen> {
  String _searchQuery = '';
  bool _isLoading = true;
  bool _canView = false;
  bool _canEdit = false;
  List<Map<String, dynamic>> _assets = [];
  final List<Map<String, dynamic>> _assetsWithSelection = [];
  bool _selectAll = false;

  @override
  void initState() {
    super.initState();
    _checkPermissions();
  }

  Future<void> _checkPermissions() async {
    try {
      final authService = Provider.of<AuthService>(context, listen: false);

      _canView = await authService.hasPermission('assets', 'view');
      _canEdit = await authService.hasPermission('assets', 'edit');

      if (_canView) {
        await _loadAssets();
      }

      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      print('خطأ في فحص الصلاحيات: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _loadAssets() async {
    try {
      // جلب الأصول من Firebase
      QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('assets')
          .get();

      _assets.clear();
      _assetsWithSelection.clear();

      for (var doc in snapshot.docs) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        Map<String, dynamic> asset = {
          'id': doc.id,
          'assetNumber': data['assetNumber'] ?? '',
          'nameEn': data['nameEn'] ?? '',
          'projectNumber': data['projectNumber'] ?? '',
          'equipmentId': data['equipmentId'] ?? '',
          'employeeName': data['employeeName'] ?? '',
          'employeeId': data['employeeId'] ?? '',
          'nameAr': data['nameAr'] ?? '',
        };

        _assets.add(asset);
        _assetsWithSelection.add({
          ...asset,
          'isSelected': false,
          'isEditing': false,
        });
      }

      // إذا لم توجد أصول في Firebase، استخدم بيانات وهمية للعرض
      if (_assets.isEmpty) {
        _createSampleAssets();
      }

    } catch (e) {
      print('خطأ في تحميل الأصول: $e');
      // في حالة الخطأ، استخدم بيانات وهمية
      _createSampleAssets();
    }
  }

  void _createSampleAssets() {
    _assets = [
      {
        'id': '1',
        'assetNumber': 'AST001',
        'nameEn': 'Dell Laptop',
        'projectNumber': 'PRJ001',
        'equipmentId': 'EQ001',
        'employeeName': 'أحمد محمد',
        'employeeId': 'EMP001',
        'nameAr': 'حاسوب محمول ديل',
      },
      {
        'id': '2',
        'assetNumber': 'AST002',
        'nameEn': 'Laser Printer',
        'projectNumber': 'PRJ001',
        'equipmentId': 'EQ002',
        'employeeName': 'فاطمة أحمد',
        'employeeId': 'EMP002',
        'nameAr': 'طابعة ليزر',
      },
      {
        'id': '3',
        'assetNumber': 'AST003',
        'nameEn': 'Office Chair',
        'projectNumber': 'PRJ002',
        'equipmentId': 'EQ003',
        'employeeName': 'سارة علي',
        'employeeId': 'EMP003',
        'nameAr': 'كرسي مكتبي',
      },
    ];

    _assetsWithSelection.clear();
    _assetsWithSelection.addAll(_assets.map((asset) => {
      ...asset,
      'isSelected': false,
      'isEditing': false,
    }));
  }

  void _toggleSelectAll() {
    if (!_canEdit) return;

    final filteredAssets = _filterAssets(_assets);

    setState(() {
      _selectAll = !_selectAll;

      for (var asset in _assetsWithSelection) {
        if (filteredAssets.any((f) => f['id'] == asset['id'])) {
          asset['isSelected'] = _selectAll;
        }
      }
    });
  }

  List<Map<String, dynamic>> _filterAssets(List<Map<String, dynamic>> assets) {
    if (_searchQuery.isEmpty) return assets;

    final query = _searchQuery.toLowerCase();
    return assets.where((asset) =>
    asset['assetNumber'].toLowerCase().contains(query) ||
        asset['nameEn'].toLowerCase().contains(query) ||
        asset['projectNumber'].toLowerCase().contains(query) ||
        asset['equipmentId'].toLowerCase().contains(query) ||
        asset['employeeName'].toLowerCase().contains(query) ||
        asset['employeeId'].toLowerCase().contains(query) ||
        asset['nameAr'].toLowerCase().contains(query)).toList();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: Text('الأصول'),
          backgroundColor: Colors.blue[700],
          foregroundColor: Colors.white,
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('جاري فحص الصلاحيات...'),
            ],
          ),
        ),
      );
    }

    if (!_canView) {
      return Scaffold(
        appBar: AppBar(
          title: Text('الأصول'),
          backgroundColor: Colors.blue[700],
          foregroundColor: Colors.white,
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.lock, size: 64, color: Colors.grey[400]),
              SizedBox(height: 16),
              Text(
                'ليس لديك صلاحية لعرض الأصول',
                style: TextStyle(fontSize: 18, color: Colors.grey[600]),
              ),
              SizedBox(height: 8),
              Text(
                'يرجى التواصل مع الإدارة للحصول على الصلاحيات المطلوبة',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey[500]),
              ),
            ],
          ),
        ),
      );
    }

    final filteredAssets = _filterAssets(_assets);
    final selectedCount = _assetsWithSelection.where((v) => v['isSelected'] == true).length;

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text('الأصول'),
        backgroundColor: Colors.blue[700],
        foregroundColor: Colors.white,
        elevation: 2,
        actions: [
          if (_canEdit) ...[
            _buildAppBarButton(Icons.edit, _hasSelectedItems ? Colors.white : Colors.grey[400]!,
                'تعديل', _hasSelectedItems ? () => _enableEditingForSelected() : null),
            const SizedBox(width: 1),
            _buildAppBarButton(Icons.save, Colors.white, 'حفظ',
                    () => _saveChanges(context)),
          ],
          _buildAppBarButton(Icons.refresh, Colors.white, 'تحديث',
                  () => _refreshData()),
        ],
      ),
      body: Column(
        children: [
          _buildSearchAndStatsBar(_assets.length, filteredAssets.length, selectedCount),
          if (_canEdit)
            Container(
              color: Colors.blue[50],
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.blue[600], size: 16),
                  SizedBox(width: 8),
                  Text(
                    'يمكنك تحديد العناصر وتعديلها',
                    style: TextStyle(
                      color: Colors.blue[700],
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          if (!_canEdit)
            Container(
              color: Colors.orange[50],
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Icon(Icons.visibility, color: Colors.orange[600], size: 16),
                  SizedBox(width: 8),
                  Text(
                    'عرض فقط - ليس لديك صلاحية للتعديل',
                    style: TextStyle(
                      color: Colors.orange[700],
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: filteredAssets.isEmpty
                ? _buildEmptyState()
                : _buildDataTable(filteredAssets),
          ),
        ],
      ),
    );
  }

  Widget _buildAppBarButton(
      IconData icon, Color color, String tooltip, VoidCallback? onPressed) {
    return IconButton(
      onPressed: onPressed,
      icon: Icon(icon, size: 22, color: color),
      tooltip: tooltip,
      padding: const EdgeInsets.all(6),
    );
  }

  bool get _hasSelectedItems {
    return _assetsWithSelection.any((asset) => asset['isSelected'] == true);
  }

  void _enableEditingForSelected() {
    if (!_canEdit) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('ليس لديك صلاحية للتعديل'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      for (var asset in _assetsWithSelection) {
        if (asset['isSelected'] == true) {
          asset['isEditing'] = true;
        }
      }
    });
  }

  Widget _buildSearchAndStatsBar(int total, int displayed, int selectedCount) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(25),
              ),
              child: Row(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 16),
                    child: Icon(Icons.search, size: 20, color: Colors.grey[600]),
                  ),
                  Expanded(
                    child: TextField(
                      decoration: const InputDecoration(
                        hintText: 'ابحث في الأصول...',
                        border: InputBorder.none,
                        contentPadding:
                        EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        isDense: true,
                      ),
                      onChanged: (value) =>
                          setState(() => _searchQuery = value),
                    ),
                  ),
                  if (_searchQuery.isNotEmpty)
                    IconButton(
                      icon: Icon(Icons.clear, size: 20, color: Colors.grey[600]),
                      onPressed: () => setState(() => _searchQuery = ''),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 16),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildCompactStat('الإجمالي', '$total', Icons.dashboard, Colors.blue),
              const SizedBox(width: 16),
              _buildCompactStat('المعروض', '$displayed', Icons.visibility, Colors.green),
              if (_canEdit) ...[
                const SizedBox(width: 16),
                _buildCompactStat('المحدد', '$selectedCount', Icons.check_box, Colors.orange),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCompactStat(
      String title, String value, IconData icon, Color color) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(height: 4),
        Text(value,
            style: TextStyle(
                fontSize: 12, fontWeight: FontWeight.bold, color: color)),
        Text(title, style: TextStyle(fontSize: 10, color: Colors.grey[600])),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.inbox_outlined, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            _searchQuery.isEmpty ? 'لا توجد أصول' : 'لم يتم العثور على نتائج',
            style: TextStyle(
                fontSize: 18, color: Colors.grey[600], fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  Widget _buildDataTable(List<Map<String, dynamic>> filteredAssets) {
    return SingleChildScrollView(
      scrollDirection: Axis.vertical,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          columnSpacing: 20,
          horizontalMargin: 12,
          dataRowMinHeight: 40,
          dataRowMaxHeight: 60,
          columns: [
            if (_canEdit)
              DataColumn(
                label: Tooltip(
                  message: _selectAll ? 'إلغاء التحديد' : 'تحديد الكل',
                  child: InkWell(
                    onTap: _toggleSelectAll,
                    child: Icon(
                      _selectAll ? Icons.check_box : Icons.check_box_outline_blank,
                      size: 20,
                      color: _selectAll ? Colors.blue[700] : Colors.grey[600],
                    ),
                  ),
                ),
              ),
            DataColumn(label: Text("رقم الأصل")),
            DataColumn(label: Text("الوصف (EN)")),
            DataColumn(label: Text("رقم المشروع")),
            DataColumn(label: Text("رقم المعدة")),
            DataColumn(label: Text("اسم الموظف")),
            DataColumn(label: Text("الرقم الوظيفي")),
            DataColumn(label: Text("الوصف (AR)")),
          ],
          rows: _assetsWithSelection
              .where((v) => filteredAssets.any((f) => f['id'] == v['id']))
              .map((asset) {
            final isEditing = asset['isEditing'] == true;

            return DataRow(
              cells: [
                if (_canEdit)
                  DataCell(
                    Checkbox(
                      value: asset['isSelected'] ?? false,
                      onChanged: (selected) {
                        setState(() {
                          asset['isSelected'] = selected ?? false;
                        });
                      },
                    ),
                  ),
                _buildCell(asset, 'assetNumber', isEditing),
                _buildCell(asset, 'nameEn', isEditing),
                _buildCell(asset, 'projectNumber', isEditing),
                _buildCell(asset, 'equipmentId', isEditing),
                _buildCell(asset, 'employeeName', isEditing),
                _buildCell(asset, 'employeeId', isEditing),
                _buildCell(asset, 'nameAr', isEditing),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }

  DataCell _buildCell(Map<String, dynamic> asset, String field, bool isEditing) {
    if (isEditing && _canEdit) {
      return DataCell(
        TextFormField(
          initialValue: asset[field]?.toString() ?? '',
          decoration: const InputDecoration(isDense: true),
          onChanged: (value) => asset[field] = value,
        ),
      );
    } else {
      return DataCell(
        Text(asset[field]?.toString() ?? ''),
      );
    }
  }

  void _saveChanges(BuildContext context) async {
    if (!_canEdit) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('ليس لديك صلاحية للحفظ'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final selectedAssets =
    _assetsWithSelection.where((v) => v['isEditing'] == true).toList();
    final selectedCount = selectedAssets.length;

    if (selectedCount == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى تحديد عناصر للحفظ')),
      );
      return;
    }

    try {
      // حفظ التعديلات في Firebase
      for (var asset in selectedAssets) {
        await FirebaseFirestore.instance
            .collection('assets')
            .doc(asset['id'])
            .set({
          'assetNumber': asset['assetNumber'] ?? '',
          'nameEn': asset['nameEn'] ?? '',
          'projectNumber': asset['projectNumber'] ?? '',
          'equipmentId': asset['equipmentId'] ?? '',
          'employeeName': asset['employeeName'] ?? '',
          'employeeId': asset['employeeId'] ?? '',
          'nameAr': asset['nameAr'] ?? '',
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تم حفظ التعديلات لـ $selectedCount عنصر')),
      );

      setState(() {
        for (var asset in _assetsWithSelection) {
          asset['isSelected'] = false;
          asset['isEditing'] = false;
        }
        _selectAll = false;
      });

    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('خطأ في حفظ التعديلات'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _refreshData() async {
    setState(() {
      _isLoading = true;
    });

    await _loadAssets();

    setState(() {
      _isLoading = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('تم تحديث البيانات'),
        backgroundColor: Colors.green,
      ),
    );
  }
}