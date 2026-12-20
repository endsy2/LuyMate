-- Fictional development data. Never put real financial data here.
INSERT OR IGNORE INTO users (id, display_name, locale) VALUES ('user_dev', 'Dara (demo)', 'km');
INSERT OR IGNORE INTO wallets (id, user_id, name, currency, opening_balance_minor) VALUES
  ('wal_dev_cash_khr', 'user_dev', 'Cash KHR', 'KHR', 200000),
  ('wal_dev_aba_usd', 'user_dev', 'ABA USD', 'USD', 15000);
