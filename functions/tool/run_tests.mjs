// Runs every test file at once. Fails if there are none, which `node --test` counts as a pass.
import { spawnSync } from 'node:child_process';
import { readdirSync } from 'node:fs';

const folder = new URL('../test/', import.meta.url);
const files = readdirSync(folder).filter((f) => f.endsWith('.test.ts'));
if (!files.length) throw new Error('No test files found');
const paths = files.map((f) => `test/${f}`);
const run = spawnSync(process.execPath, ['--test', '--test-reporter=spec', ...paths], {
  cwd: new URL('../', import.meta.url),
  stdio: 'inherit',
});
process.exit(run.status ?? 1);
