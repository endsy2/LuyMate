import type { ContentfulStatusCode } from 'hono/utils/http-status';

/** Error with a stable machine-readable code returned to clients. */
export class AppError extends Error {
  constructor(
    readonly status: ContentfulStatusCode,
    readonly code: string,
    message: string,
  ) {
    super(message);
  }
}

export const errorBody = (code: string, message: string) => ({ error: { code, message } });
