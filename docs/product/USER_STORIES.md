# User stories (MVP)

Format: **ID — As a … I want … so that …** → acceptance summary → tickets. "VS" marks the vertical slice.

## Account
- **US-01** As a new user I want to start without a password so that I can try LuyMate in seconds. → App registers the device, stores a token securely, creates default wallets. → LM-010, LM-011, LM-020
- **US-02** As a user I want the app in Khmer by default and switchable to English. → Khmer on first launch; choice persists. → LM-005, LM-013

## Recording money
- **US-03 (VS)** As a user I want to say "ថ្ងៃនេះខ្ញុំចាយ ១២០០០ រៀល ទិញបាយ" and see a preview so that I can save it without typing. → Preview shows ចំណាយ ១២,០០០ ៛ (អាហារ) ថ្ងៃនេះ. → LM-060, LM-050
- **US-04 (VS)** As a user I want to confirm a preview with one tap so that nothing is saved without my approval. → One confirm saves exactly once even on retry. → LM-050
- **US-05** As a user I want to say several expenses at once ("I spent $2 on coffee and 8000 riel on lunch"). → Two items, each in its currency/wallet. → LM-050 (API done in LM-003)
- **US-06** As a user I want the assistant to ask when I forget the currency instead of guessing. → "តើជាប្រាក់រៀល ឬដុល្លារ?" → LM-053
- **US-07** As a user I want to fix a preview (amount, category, wallet) before saving. → LM-051
- **US-08** As a user I want to add a transaction manually when I can't speak. → LM-031, LM-030
- **US-09** As a user I want to photograph a receipt to create an expense. → LM-110
- **US-10** As a user I want to record income ("ខ្ញុំទទួលបានប្រាក់ខែ ៩០០ ដុល្លារ"). → Covered by assistant; manual in LM-031

## Understanding my money
- **US-11 (VS)** As a user I want to see today's spending per currency right after saving. → Home shows updated totals. → LM-080, LM-081
- **US-12 (VS)** As a user I want to hear a Khmer confirmation after saving so that I don't have to look at the screen. → Spoken "បានរក្សាទុក…" with text fallback. → LM-070, LM-071
- **US-13** As a user I want to ask "ខែនេះខ្ញុំចាយលុយអស់ប៉ុន្មាន?" and hear the answer. → Answer per currency. → LM-050 (API done)
- **US-14** As a user I want my wallet balances. → LM-021, LM-022
- **US-15** As a user I want a monthly category chart. → LM-082
- **US-16** As a user I want to compare this month with last month. → LM-083

## Planning
- **US-17** As a user I want monthly budgets per category and alerts near the limit. → LM-090, LM-091, LM-092
- **US-18** As a user I want savings goals. → LM-100, LM-101

## Trust, privacy, reliability
- **US-19** As a user I want my data private and isolated. → LM-130, LM-132
- **US-20** As a user I want to export or delete my data. → LM-132
- **US-21** As a user I want the app to work with poor connectivity. → LM-120, LM-121
- **US-22** As a user I want the app to keep working when AI is unavailable (manual entry offered). → API returns AI_UNAVAILABLE / AI_QUOTA_EXHAUSTED; app handles it in LM-050
