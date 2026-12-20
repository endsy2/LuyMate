-- Built-in categories (mirrors src/db/system-categories.ts; checked by test/db.test.ts)
INSERT INTO categories (id, user_id, key, kind, name_km, name_en) VALUES
('cat_food', NULL, 'food', 'expense', 'អាហារ', 'Food'),
('cat_drinks', NULL, 'drinks', 'expense', 'ភេសជ្ជៈ', 'Drinks & coffee'),
('cat_transport', NULL, 'transport', 'expense', 'ការធ្វើដំណើរ', 'Transport'),
('cat_shopping', NULL, 'shopping', 'expense', 'ទិញឥវ៉ាន់', 'Shopping'),
('cat_bills', NULL, 'bills', 'expense', 'វិក្កយបត្រ', 'Bills & utilities'),
('cat_phone_internet', NULL, 'phone_internet', 'expense', 'ទូរស័ព្ទ និងអ៊ីនធឺណិត', 'Phone & internet'),
('cat_health', NULL, 'health', 'expense', 'សុខភាព', 'Health'),
('cat_education', NULL, 'education', 'expense', 'ការសិក្សា', 'Education'),
('cat_entertainment', NULL, 'entertainment', 'expense', 'កម្សាន្ត', 'Entertainment'),
('cat_family', NULL, 'family', 'expense', 'គ្រួសារ', 'Family'),
('cat_other_expense', NULL, 'other_expense', 'expense', 'ចំណាយផ្សេងៗ', 'Other expense'),
('cat_salary', NULL, 'salary', 'income', 'ប្រាក់ខែ', 'Salary'),
('cat_business', NULL, 'business', 'income', 'អាជីវកម្ម', 'Business'),
('cat_gift', NULL, 'gift', 'income', 'អំណោយ', 'Gift'),
('cat_other_income', NULL, 'other_income', 'income', 'ចំណូលផ្សេងៗ', 'Other income');
