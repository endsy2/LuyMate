import { z } from '@hono/zod-openapi';
import { AppError } from './errors';

/** Shared OpenAPI response helpers for route files. */
export const errorSchema = z.object({ error: z.object({ code: z.string(), message: z.string() }) });
export const err = (description: string) => ({
  content: { 'application/json': { schema: errorSchema } },
  description,
});
export const json = <T extends z.ZodType>(schema: T, description: string) => ({
  content: { 'application/json': { schema } },
  description,
});
export const security = [{ bearerAuth: [] }];

/** 400 VALIDATION_ERROR naming the invalid fields only (values are never echoed). */
export const validationHook = (result: {
  success: boolean;
  error?: { issues: Array<{ path: PropertyKey[] }> };
}) => {
  if (!result.success) {
    const fields = [...new Set(result.error!.issues.map((i) => i.path.join('.') || '(body)'))].join(
      ', ',
    );
    throw new AppError(400, 'VALIDATION_ERROR', `Invalid fields: ${fields}`);
  }
};
