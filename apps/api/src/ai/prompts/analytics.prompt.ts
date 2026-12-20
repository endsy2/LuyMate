import { CATEGORY_KEYS } from '../../db/system-categories';
import { PERIODS } from '../schemas/intent.schema';

export const ANALYTICS_RULES = `
Question rules:
- Questions about spending, income, balance, budgets or history are read-only intents.
- query.period: one of ${PERIODS.join(', ')}; null if not stated (the app defaults to today/this month).
- query.compareTo: second period for GET_SPENDING_COMPARISON, else null.
- query.categoryKey: one of ${CATEGORY_KEYS.join(', ')} if the question is about one category, else null.
- Never answer with numbers yourself. The application looks up real data.
`.trim();
