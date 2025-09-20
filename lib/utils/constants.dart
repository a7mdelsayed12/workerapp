class AppConstants {
  // بيانات الأدمن
  static const String adminEmployeeId = '101601';
  static const String adminPassword   = '111111';

  // أقسام العمل (أضفنا 'الإدارة' ليطابق قسم الأدمن)
  static const List<String> departments = [
    'الإدارة',
    'المستودع',
    'الصيانة',
    'المشتريات',
  ];

  // الأدوار حسب القسم
  static const Map<String, List<String>> rolesByDepartment = {
    'المستودع': ['أمين مستودع'],
    'الصيانة': ['ميكانيكي'],
    'المشتريات': ['مسؤول مشتريات'],
    'الإدارة': ['Admin'], // إذا أردت دوراً إضافياً للأدمن
  };

  // فئات القطع
  static const List<String> itemCategories = [
    'دكتايل',
    'استيل',
    'طفاية حريق',
    'بولي اثيلين',
    'بي في سي',
    'حديد',
    'عدادات',
    'سيارات ومعدات',
    'خرطوم جيت',
    'اسطوانة قطر',
    'اسفلت',
    'دهانات',
    'كهرباء',
  ];

  // وحدات القياس
  static const List<String> units = [
    'حبه',
    'متر',
    'كرتونه',
    'برميل',
    'علبه',
    'جالون',
  ];

  // حالات الطلبات
  static const String statusPending = 'pending';
  static const String statusApproved = 'approved';
  static const String statusRejected = 'rejected';

  // أنواع الإصلاح
  static const List<String> repairTypes = [
    'تغيير زيت',
    'تغيير فلتر زيت',
    'تغيير فلتر بنزين',
    'تغيير فلتر هواء',
    'إصلاح مكيف',
    'إصلاح فرامل',
    'أخرى',
  ];
}