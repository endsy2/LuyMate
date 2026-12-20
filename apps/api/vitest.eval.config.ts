import { defineConfig } from 'vitest/config';

// Real-model evaluation. Opt-in only: `RUN_GEMINI_EVAL=1 GEMINI_API_KEY=... pnpm eval:gemini`.
// Never run in CI. Runs in Node, outside the Workers pool.
export default defineConfig({
  test: { include: ['src/**/*.eval.test.ts'], testTimeout: 600_000 },
});
