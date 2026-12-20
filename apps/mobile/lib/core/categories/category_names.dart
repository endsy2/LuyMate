/// Names of the built-in categories (mirror of apps/api/src/db/system-categories.ts).
/// Custom categories come from GET /api/v1/categories; unknown keys fall back to the key itself.
const systemCategoryNames = <String, ({String km, String en, String kind})>{
  'food': (km: 'អាហារ', en: 'Food', kind: 'expense'),
  'drinks': (km: 'ភេសជ្ជៈ', en: 'Drinks & coffee', kind: 'expense'),
  'transport': (km: 'ការធ្វើដំណើរ', en: 'Transport', kind: 'expense'),
  'shopping': (km: 'ទិញឥវ៉ាន់', en: 'Shopping', kind: 'expense'),
  'bills': (km: 'វិក្កយបត្រ', en: 'Bills & utilities', kind: 'expense'),
  'phone_internet': (km: 'ទូរស័ព្ទ និងអ៊ីនធឺណិត', en: 'Phone & internet', kind: 'expense'),
  'health': (km: 'សុខភាព', en: 'Health', kind: 'expense'),
  'education': (km: 'ការសិក្សា', en: 'Education', kind: 'expense'),
  'entertainment': (km: 'កម្សាន្ត', en: 'Entertainment', kind: 'expense'),
  'family': (km: 'គ្រួសារ', en: 'Family', kind: 'expense'),
  'other_expense': (km: 'ចំណាយផ្សេងៗ', en: 'Other expense', kind: 'expense'),
  'salary': (km: 'ប្រាក់ខែ', en: 'Salary', kind: 'income'),
  'business': (km: 'អាជីវកម្ម', en: 'Business', kind: 'income'),
  'gift': (km: 'អំណោយ', en: 'Gift', kind: 'income'),
  'other_income': (km: 'ចំណូលផ្សេងៗ', en: 'Other income', kind: 'income'),
};

String categoryName(String key, {required bool khmer}) {
  final n = systemCategoryNames[key];
  if (n == null) return key;
  return khmer ? n.km : n.en;
}
