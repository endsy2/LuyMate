import { cloudflareTest, readD1Migrations } from '@cloudflare/vitest-plugin';
import { defineConfig } from 'vitest/config';

// Tests run inside workerd (Miniflare) with a local, per-file isolated D1. No network, no Gemini.
export default defineConfig(async () => {
  const migrations = await readD1Migrations('./migrations');
  return {
    plugins: [
      cloudflareTest({
        wrangler: { configPath: './wrangler.jsonc' },
        miniflare: {
          bindings: {
            APP_ENV: 'test',
            AI_PROVIDER: 'mock',
            AI_RETRY_BASE_MS: '0',
            // Burst limiting has its own tests (test/security.test.ts); other suites make many calls.
            RATE_LIMIT_PER_MINUTE: '100000',
            JWT_SECRET: 'test-only-secret-not-used-anywhere-else-000',
            TEST_MIGRATIONS: migrations,
          },
        },
      }),
    ],
    test: {
      include: ['test/**/*.test.ts', 'src/**/*.test.ts'],
      exclude: ['**/*.eval.test.ts', 'node_modules/**'],
      setupFiles: ['./test/apply-migrations.ts'],
    },
  };
});
