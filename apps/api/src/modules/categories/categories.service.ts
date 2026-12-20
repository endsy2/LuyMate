import { and, asc, eq, isNull, or } from 'drizzle-orm';
import type { Db } from '../../db/client';
import { categories } from '../../db/schema';
import { AppError } from '../../lib/errors';
import { newId } from '../../lib/ids';

export type CategoryKind = 'expense' | 'income';

const visibleTo = (userId: string) => or(isNull(categories.userId), eq(categories.userId, userId));

/** System categories (user_id NULL) first, then the caller's own, oldest first. */
export async function listCategories(db: Db, userId: string) {
  const rows = await db
    .select({
      key: categories.key,
      kind: categories.kind,
      nameKm: categories.nameKm,
      nameEn: categories.nameEn,
      userId: categories.userId,
    })
    .from(categories)
    .where(visibleTo(userId))
    .orderBy(asc(categories.createdAt), asc(categories.id));
  return rows
    .map(({ userId: owner, ...c }) => ({ ...c, system: owner === null }))
    .sort((a, b) => Number(b.system) - Number(a.system));
}

/** A key visible to the caller (system or own custom); another user's custom key resolves to undefined. */
export async function findCategory(db: Db, userId: string, key: string) {
  const [row] = await db
    .select({ id: categories.id, key: categories.key, kind: categories.kind })
    .from(categories)
    .where(and(eq(categories.key, key), visibleTo(userId)));
  return row;
}

/** Resolve a key and check it fits the transaction type. */
export async function resolveCategory(db: Db, userId: string, key: string, kind: CategoryKind) {
  const category = await findCategory(db, userId, key);
  if (!category) throw new AppError(400, 'UNKNOWN_CATEGORY', 'Category not found');
  if (category.kind !== kind)
    throw new AppError(400, 'CATEGORY_MISMATCH', 'Category does not match the transaction type');
  return category;
}

/** "Street food!" → "c_street_food". The prefix keeps custom keys apart from system keys. */
export function customKey(nameEn: string): string {
  const slug = nameEn
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, '_')
    .replace(/^_+|_+$/g, '')
    .slice(0, 30);
  return `c_${slug || crypto.randomUUID().slice(0, 8)}`;
}

export async function createCategory(
  db: Db,
  userId: string,
  input: { kind: CategoryKind; nameKm: string; nameEn: string },
  now: number,
) {
  const key = customKey(input.nameEn);
  const result = await db
    .insert(categories)
    .values({ id: newId('cat'), userId, key, ...input, createdAt: now })
    .onConflictDoNothing({ target: [categories.userId, categories.key] });
  if (result.meta.changes !== 1)
    throw new AppError(409, 'CATEGORY_EXISTS', 'You already have a category with this name');
  return { key, ...input, system: false };
}

/** Only the caller's custom categories can be renamed; the key never changes. */
export async function renameCategory(
  db: Db,
  userId: string,
  key: string,
  patch: { nameKm?: string; nameEn?: string },
) {
  const category = await findCategory(db, userId, key);
  if (!category) throw new AppError(404, 'CATEGORY_NOT_FOUND', 'Category not found');
  const [row] = await db
    .update(categories)
    .set(patch)
    .where(and(eq(categories.id, category.id), eq(categories.userId, userId)))
    .returning({
      key: categories.key,
      kind: categories.kind,
      nameKm: categories.nameKm,
      nameEn: categories.nameEn,
    });
  if (!row)
    throw new AppError(403, 'SYSTEM_CATEGORY_READONLY', 'Built-in categories cannot be renamed');
  return { ...row, system: false };
}
