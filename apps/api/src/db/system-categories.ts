/** Built-in categories. Seeded by migrations/0001_system_categories.sql (keep in sync; tested). */
export const SYSTEM_CATEGORIES = [
  { key: 'food', kind: 'expense', nameKm: 'អាហារ', nameEn: 'Food' },
  { key: 'drinks', kind: 'expense', nameKm: 'ភេសជ្ជៈ', nameEn: 'Drinks & coffee' },
  { key: 'transport', kind: 'expense', nameKm: 'ការធ្វើដំណើរ', nameEn: 'Transport' },
  { key: 'shopping', kind: 'expense', nameKm: 'ទិញឥវ៉ាន់', nameEn: 'Shopping' },
  { key: 'bills', kind: 'expense', nameKm: 'វិក្កយបត្រ', nameEn: 'Bills & utilities' },
  { key: 'phone_internet', kind: 'expense', nameKm: 'ទូរស័ព្ទ និងអ៊ីនធឺណិត', nameEn: 'Phone & internet' },
  { key: 'health', kind: 'expense', nameKm: 'សុខភាព', nameEn: 'Health' },
  { key: 'education', kind: 'expense', nameKm: 'ការសិក្សា', nameEn: 'Education' },
  { key: 'entertainment', kind: 'expense', nameKm: 'កម្សាន្ត', nameEn: 'Entertainment' },
  { key: 'family', kind: 'expense', nameKm: 'គ្រួសារ', nameEn: 'Family' },
  { key: 'other_expense', kind: 'expense', nameKm: 'ចំណាយផ្សេងៗ', nameEn: 'Other expense' },
  { key: 'salary', kind: 'income', nameKm: 'ប្រាក់ខែ', nameEn: 'Salary' },
  { key: 'business', kind: 'income', nameKm: 'អាជីវកម្ម', nameEn: 'Business' },
  { key: 'gift', kind: 'income', nameKm: 'អំណោយ', nameEn: 'Gift' },
  { key: 'other_income', kind: 'income', nameKm: 'ចំណូលផ្សេងៗ', nameEn: 'Other income' },
] as const;

export type CategoryKey = (typeof SYSTEM_CATEGORIES)[number]['key'];
export const CATEGORY_KEYS = SYSTEM_CATEGORIES.map((c) => c.key) as [CategoryKey, ...CategoryKey[]];
export const systemCategoryId = (key: CategoryKey) => `cat_${key}`;
