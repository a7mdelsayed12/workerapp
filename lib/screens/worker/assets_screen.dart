// استبدل تطبيق العمال بهذا الكود المحدث:

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';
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
  bool _showSelectedOnly = false;
  List<Map<String, dynamic>> _assets = [];
  final List<String> _selectedAssetIds = [];
  bool _selectAll = false;
  StreamSubscription<QuerySnapshot>? _assetsSubscription;

  @override
  void initState() {
    super.initState();
    _checkPermissions();
  }

  @override
  void dispose() {
    _assetsSubscription?.cancel();
    super.dispose();
  }

  Future<void> _checkPermissions() async {
    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      _canView = await authService.hasPermission('assets', 'view');
      _canEdit = await authService.hasPermission('assets', 'edit');

      if (_canView) {
        _setupAssetsStream();
      } else {
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      print('خطأ في فحص الصلاحيات: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _setupAssetsStream() {
    try {
      _assetsSubscription = FirebaseFirestore.instance
          .collection('assets')
          .orderBy('createdAt', descending: true)
          .snapshots()
          .listen((QuerySnapshot snapshot) {

        _assets.clear();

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
            'createdAt': data['createdAt'],
            'updatedAt': data['updatedAt'],
            'status': data['status'] ?? 'active',
            'category': data['category'] ?? '',
            'location': data['location'] ?? '',
            'condition': data['condition'] ?? '',
          };
          _assets.add(asset);
        }

        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }, onError: (error) {
        print('خطأ في stream الأصول: $error');
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('خطأ في تحميل البيانات: $error'),
              backgroundColor: Colors.red,
              action: SnackBarAction(
                label: 'إعادة المحاولة',
                textColor: Colors.white,
                onPressed: () => _setupAssetsStream(),
              ),
            ),
          );
        }
      });
    } catch (e) {
      print('خطأ في إعداد stream: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  List<Map<String, dynamic>> _filterAssets(List<Map<String, dynamic>> assets) {
    List<Map<String, dynamic>> filtered = assets;

    // فلترة حسب المحدد فقط أولاً
    if (_showSelectedOnly) {
      filtered = filtered.where((asset) => _selectedAssetIds.contains(asset['id'])).toList();
    }

    // ثم فلترة حسب النص المكتوب
    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      filtered = filtered.where((asset) =>
      asset['assetNumber'].toLowerCase().contains(query) ||
          asset['nameEn'].toLowerCase().contains(query) ||
          asset['projectNumber'].toLowerCase().contains(query) ||
          asset['equipmentId'].toLowerCase().contains(query) ||
          asset['employeeName'].toLowerCase().contains(query) ||
          asset['employeeId'].toLowerCase().contains(query) ||
          asset['nameAr'].toLowerCase().contains(query)).toList();
    }

    return filtered;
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
              Text('جاري تحميل البيانات...'),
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
    final selectedAssets = _assets.where((asset) => _selectedAssetIds.contains(asset['id'])).toList();

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        centerTitle: true,
        title: Text('الأصول'),
        backgroundColor: Colors.blue[600],
        foregroundColor: Colors.white,
        elevation: 0,
        automaticallyImplyLeading: false,

        // الأزرار على اليسار
        leading: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // الـ 3 نقاط
            PopupMenuButton<String>(
              icon: Icon(Icons.more_vert, color: Colors.white, size: 20),
              onSelected: (value) {
                switch (value) {
                  case 'refresh':
                    _refreshData();
                    break;
                  case 'select_all':
                    _toggleSelectAll(filteredAssets);
                    break;
                  case 'clear_selection':
                    _clearSelection();
                    break;
                  case 'save':
                    if (_canEdit) _saveChanges(context);
                    break;
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: 'refresh',
                  child: Row(
                    children: [
                      Icon(Icons.refresh, size: 18, color: Colors.blue),
                      SizedBox(width: 6),
                      Text('تحديث', style: TextStyle(fontSize: 13)),
                    ],
                  ),
                ),
                if (_canEdit) ...[
                  PopupMenuDivider(),
                  PopupMenuItem(
                    value: 'save',
                    child: Row(
                      children: [
                        Icon(Icons.save, size: 18, color: Colors.green),
                        SizedBox(width: 6),
                        Text('حفظ', style: TextStyle(fontSize: 13)),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'select_all',
                    child: Row(
                      children: [
                        Icon(Icons.select_all, size: 18, color: Colors.purple),
                        SizedBox(width: 6),
                        Text('تحديد الكل', style: TextStyle(fontSize: 13)),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'clear_selection',
                    enabled: _selectedAssetIds.isNotEmpty,
                    child: Row(
                      children: [
                        Icon(Icons.clear_all, size: 18, color: _selectedAssetIds.isNotEmpty ? Colors.red : Colors.grey),
                        SizedBox(width: 6),
                        Text('إلغاء التحديد', style: TextStyle(fontSize: 13, color: _selectedAssetIds.isNotEmpty ? Colors.red : Colors.grey)),
                      ],
                    ),
                  ),
                ],
              ],
            ),

            // زر تحديد البحث (يظهر فقط عند البحث)
            if (_searchQuery.isNotEmpty && _canEdit)
              _buildAppBarButton(
                'تحديد\nالبحث',
                Icons.search,
                Colors.purple,
                    () => _selectSearchResults(filteredAssets),
              ),

            // زر عرض المحدد (يظهر فقط عند وجود تحديد)
            if (_selectedAssetIds.isNotEmpty && _canEdit)
              _buildAppBarButton(
                _showSelectedOnly ? 'عرض\nالكل' : 'عرض\nالمحدد',
                Icons.filter_list,
                _showSelectedOnly ? Colors.orange : Colors.teal,
                    () => _toggleShowSelectedOnly(),
              ),
          ],
        ),
        leadingWidth: _calculateLeadingWidth(),

        // زر الرجوع على اليمين
        actions: [
          IconButton(
            icon: Icon(Icons.arrow_forward, size: 20),
            onPressed: () => Navigator.pop(context),
            tooltip: 'رجوع',
          ),
        ],
      ),

      body: Column(
        children: [
          // شريط الإحصائيات والبحث المحسن
          Container(
            color: Colors.white,
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                // الإحصائيات
                Row(
                  children: [
                    _buildStatCard('الأصول', '${_assets.length}', Colors.blue),
                    SizedBox(width: 10),
                    _buildStatCard('المعروض', '${filteredAssets.length}', Colors.green),
                    if (_canEdit) ...[
                      SizedBox(width: 10),
                      _buildStatCard('المحدد', '${_selectedAssetIds.length}', Colors.orange),
                    ],
                  ],
                ),

                Spacer(),

                // البحث
                Container(
                  width: 200,
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          decoration: InputDecoration(
                            prefixIcon: Icon(Icons.search, color: Colors.grey[600], size: 18),
                            hintText: 'ابحث في الأصول...',
                            hintStyle: TextStyle(fontSize: 12),
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          ),
                          onChanged: (value) => setState(() => _searchQuery = value),
                        ),
                      ),
                      if (_searchQuery.isNotEmpty)
                        IconButton(
                          icon: Icon(Icons.clear, size: 16, color: Colors.grey[600]),
                          onPressed: () => setState(() => _searchQuery = ''),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // شريط الإشعار حسب الصلاحيات
          if (_canEdit)
            Container(
              color: Colors.blue[50],
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.blue[600], size: 16),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'يمكنك تحديد العناصر وتعديلها',
                      style: TextStyle(
                        color: Colors.blue[700],
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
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
                  Expanded(
                    child: Text(
                      'عرض فقط - ليس لديك صلاحية للتعديل',
                      style: TextStyle(
                        color: Colors.orange[700],
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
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

  Widget _buildStatCard(String title, String value, Color color) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_getStatIcon(title), size: 16, color: color),
          SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 10,
              color: color.withOpacity(0.8),
              height: 1.2,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAppBarButton(String title, IconData icon, Color color, VoidCallback onPressed) {
    return Container(
      margin: EdgeInsets.only(right: 6),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.2),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: Colors.white.withOpacity(0.3)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: Colors.white),
              SizedBox(height: 3),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 9,
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  height: 1.1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            _searchQuery.isEmpty ? Icons.inbox_outlined : Icons.search_off,
            size: 64,
            color: Colors.grey[400],
          ),
          SizedBox(height: 16),
          Text(
            _searchQuery.isEmpty ? 'لا توجد أصول مسجلة' : 'لم يتم العثور على نتائج',
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
          if (_searchQuery.isEmpty) ...[
            SizedBox(height: 8),
            Text(
              'لم يتم إضافة أي أصول من صفحة الإدارة بعد',
              style: TextStyle(color: Colors.grey[500]),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDataTable(List<Map<String, dynamic>> filteredAssets) {
    return Card(
      margin: EdgeInsets.all(16),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SingleChildScrollView(
                child: DataTable(
                  columnSpacing: 24,
                  headingRowColor: MaterialStateProperty.all(Colors.grey[100]),
                  dataRowHeight: 60,
                  headingTextStyle: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                    fontSize: 13,
                  ),
                  columns: [
                    if (_canEdit)
                      DataColumn(
                        label: Tooltip(
                          message: _selectAll ? 'إلغاء التحديد' : 'تحديد الكل',
                          child: InkWell(
                            onTap: () => _toggleSelectAll(filteredAssets),
                            child: Container(
                              padding: EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(4),
                                color: _getCheckboxHeaderColor(),
                              ),
                              child: Icon(
                                _selectAll ? Icons.check_box : Icons.check_box_outline_blank,
                                size: 20,
                                color: _getCheckboxIconColor(),
                              ),
                            ),
                          ),
                        ),
                      ),
                    DataColumn(label: Text('رقم الأصل')),
                    DataColumn(label: Text('الوصف بالإنجليزي')),
                    DataColumn(label: Text('رقم المشروع')),
                    DataColumn(label: Text('رقم المعدة')),
                    DataColumn(label: Text('اسم الموظف')),
                    DataColumn(label: Text('الرقم الوظيفي')),
                    DataColumn(label: Text('الوصف بالعربي')),
                  ],
                  rows: filteredAssets.map((asset) {
                    final isSelected = _selectedAssetIds.contains(asset['id']);
                    final isEditing = asset['isEditing'] == true;

                    return DataRow(
                      selected: isSelected,
                      cells: [
                        if (_canEdit)
                          DataCell(
                            Checkbox(
                              value: isSelected,
                              onChanged: (selected) {
                                setState(() {
                                  if (selected == true) {
                                    _selectedAssetIds.add(asset['id']);
                                  } else {
                                    _selectedAssetIds.remove(asset['id']);
                                  }
                                  _updateSelectAllState(filteredAssets);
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
            ),
          ),
        ],
      ),
    );
  }

  DataCell _buildCell(Map<String, dynamic> asset, String field, bool isEditing) {
    if (isEditing && _canEdit) {
      return DataCell(
        Container(
          width: field == 'nameEn' || field == 'employeeName' || field == 'nameAr' ? 160 : 80,
          child: TextFormField(
            initialValue: asset[field]?.toString() ?? '',
            decoration: const InputDecoration(
              isDense: true,
              contentPadding: EdgeInsets.all(8),
            ),
            style: TextStyle(fontSize: 12),
            onChanged: (value) => asset[field] = value,
          ),
        ),
      );
    } else {
      return DataCell(
        Container(
          width: field == 'nameEn' || field == 'employeeName' || field == 'nameAr' ? 160 : 80,
          child: Text(
            asset[field]?.toString() ?? '',
            style: TextStyle(
              fontSize: 12,
              fontWeight: field == 'assetNumber' ? FontWeight.w600 : FontWeight.normal,
              color: field == 'assetNumber' && _selectedAssetIds.contains(asset['id'])
                  ? Colors.blue[800]
                  : Colors.black87,
            ),
            overflow: TextOverflow.ellipsis,
            maxLines: field == 'nameEn' || field == 'employeeName' || field == 'nameAr' ? 2 : 1,
          ),
        ),
      );
    }
  }

  // الدوال المساعدة
  IconData _getStatIcon(String title) {
    switch (title) {
      case 'الأصول':
        return Icons.inventory;
      case 'المعروض':
        return Icons.visibility;
      case 'المحدد':
        return Icons.check_box;
      default:
        return Icons.assessment;
    }
  }

  Color _getCheckboxHeaderColor() {
    if (_selectAll) {
      return Colors.blue[100]!;
    } else if (_selectedAssetIds.isNotEmpty) {
      return Colors.orange[100]!;
    } else {
      return Colors.transparent;
    }
  }

  Color _getCheckboxIconColor() {
    if (_selectAll) {
      return Colors.blue[700]!;
    } else if (_selectedAssetIds.isNotEmpty) {
      return Colors.orange[700]!;
    } else {
      return Colors.grey[600]!;
    }
  }

  double _calculateLeadingWidth() {
    double width = 56;
    if (_searchQuery.isNotEmpty && _canEdit) width += 60;
    if (_selectedAssetIds.isNotEmpty && _canEdit) width += 60;
    return width;
  }

  void _toggleShowSelectedOnly() {
    setState(() {
      _showSelectedOnly = !_showSelectedOnly;
    });
  }

  void _selectSearchResults(List<Map<String, dynamic>> assets) {
    setState(() {
      for (var asset in assets) {
        if (!_selectedAssetIds.contains(asset['id'])) {
          _selectedAssetIds.add(asset['id']);
        }
      }
      _updateSelectAllState(assets);
    });
  }

  void _toggleSelectAll(List<Map<String, dynamic>> assets) {
    setState(() {
      _selectAll = !_selectAll;
      if (_selectAll) {
        for (var asset in assets) {
          if (!_selectedAssetIds.contains(asset['id'])) {
            _selectedAssetIds.add(asset['id']);
          }
        }
      } else {
        for (var asset in assets) {
          _selectedAssetIds.remove(asset['id']);
        }
      }
    });
  }

  void _updateSelectAllState(List<Map<String, dynamic>> assets) {
    final allDisplayedSelected = assets.every((asset) => _selectedAssetIds.contains(asset['id']));
    setState(() {
      _selectAll = allDisplayedSelected && assets.isNotEmpty;
    });
  }

  void _clearSelection() {
    setState(() {
      _selectedAssetIds.clear();
      _selectAll = false;
      _showSelectedOnly = false;
    });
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

    final selectedAssets = _assets.where((asset) =>
    _selectedAssetIds.contains(asset['id']) && asset['isEditing'] == true).toList();

    if (selectedAssets.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى تحديد عناصر للحفظ')),
      );
      return;
    }

    try {
      for (var asset in selectedAssets) {
        await FirebaseFirestore.instance
            .collection('assets')
            .doc(asset['id'])
            .update({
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
        SnackBar(
          content: Text('تم حفظ التعديلات لـ ${selectedAssets.length} عنصر'),
          backgroundColor: Colors.green,
        ),
      );

      setState(() {
        for (var asset in _assets) {
          asset['isEditing'] = false;
        }
        _selectedAssetIds.clear();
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
    _assetsSubscription?.cancel();
    _setupAssetsStream();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('تم تحديث البيانات'),
        backgroundColor: Colors.green,
      ),
    );
  }
}