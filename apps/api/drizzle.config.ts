import { defineConfig } from 'drizzle-kit';

// Generates SQL migrations into ./migrations; Wrangler applies them to D1.
export default defineConfig({
  dialect: 'sqlite',
  schema: './src/db/schema.ts',
  out: './migrations',
});
