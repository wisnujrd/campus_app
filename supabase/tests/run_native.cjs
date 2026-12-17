const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { execFileSync } = require('node:child_process');

function run() {
  const pgModule = process.argv[2];
  assert.ok(pgModule && fs.existsSync(pgModule), 'Pass the absolute path to the pg test module');
  const local = { ...process.env, DO_NOT_TRACK: '1' };
  const cwd = process.env.KAMPUSONE_NATIVE_WORKDIR;
  const alternate = Boolean(cwd);
  const container = alternate ? 'supabase_db_kampusone-stage4cr-fixture' : 'supabase_db_kampusone-local';
  const command = 'npx --no-install supabase status -o json';
  const cli = process.platform === 'win32' ? 'cmd.exe' : 'npx';
  const args = process.platform === 'win32'
    ? ['/d', '/c', command]
    : ['--no-install', 'supabase', 'status', '-o', 'json'];
  let status;
  try {
    status = JSON.parse(execFileSync(cli, args, {
      cwd, env: local, encoding: 'utf8', stdio: ['ignore', 'pipe', 'pipe'],
    }));
  } catch {
    throw new Error('Could not read local Supabase status. Start the local project first.');
  }
  const api = new URL(status.API_URL);
  assert.ok(['127.0.0.1','localhost'].includes(api.hostname) && api.port === (alternate ? '46221' : '54321'));
  const db = new URL(status.DB_URL);
  assert.ok(['127.0.0.1', 'localhost'].includes(db.hostname) &&
    db.port === (alternate ? '46222' : '54322') && db.pathname === '/postgres', 'Expected the local database');
  assert.ok(status.SERVICE_ROLE_KEY && status.ANON_KEY, 'Expected local API credentials');
  const env = {
    ...local,
    KAMPUSONE_LOCAL_API_ORIGIN: api.origin,
    KAMPUSONE_LOCAL_DB_CONTAINER: container,
    KAMPUSONE_LOCAL_DB_URL: status.DB_URL,
    KAMPUSONE_LOCAL_SERVICE_KEY: status.SERVICE_ROLE_KEY,
    KAMPUSONE_LOCAL_ANON_KEY: status.ANON_KEY,
    KAMPUSONE_TEST_PG: path.resolve(pgModule),
  };
  const psql = ['exec', '-i', container, 'psql',
    '-U', 'postgres', '-d', 'postgres', '-XAt', '-v', 'ON_ERROR_STOP=1'];
  for (const file of ['native_catalog.sql', 'native_smoke.sql']) {
    const output = execFileSync('docker', psql, {
      input: fs.readFileSync(path.join(__dirname, file)),
      encoding: 'utf8', stdio: ['pipe', 'pipe', 'inherit'],
    });
    if (file === 'native_catalog.sql') console.log(output.trim());
    console.log('PASS', file);
  }
  for (const [file, ...flags] of [
    ['local_check.cjs', '--native'],
    ['native_http.cjs'],
    ['native_concurrency.cjs'],
  ]) {
    execFileSync(process.execPath, [path.join(__dirname, file), ...flags], {
      env, stdio: 'inherit',
    });
  }
}

try {
  run();
} catch (error) {
  console.error(error.message);
  process.exitCode = 1;
}
