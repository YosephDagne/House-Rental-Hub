const test = require('node:test');
const assert = require('node:assert/strict');
const { execFileSync } = require('node:child_process');
const path = require('node:path');
const jwt = require('jsonwebtoken');

const backendRoot = path.resolve(__dirname, '..');

function runEnvCheck(extraEnv) {
  execFileSync(
    process.execPath,
    ['-e', "require('./dist/config/env.js')"],
    {
      cwd: backendRoot,
      env: {
        PATH: process.env.PATH,
        NODE_ENV: 'production',
        PORT: '5000',
        ...extraEnv,
      },
      stdio: 'pipe',
    },
  );
}

const VALID_PROD_ENV = {
  JWT_SECRET: 'a'.repeat(40),
  JWT_REFRESH_SECRET: 'b'.repeat(40),
  CORS_ORIGIN: 'https://admin.betora.et,https://betora.et',
  MONGODB_URI: 'mongodb+srv://user:pass@cluster.mongodb.net/betora',
  CLOUDINARY_CLOUD_NAME: 'demo-cloud',
  CLOUDINARY_API_KEY: '123456',
  CLOUDINARY_API_SECRET: 'secret-key-value',
  AFROMESSAGE_API_TOKEN: 'sms-token-value',
};

test('env validation: accepts valid production config and defaults AUTO_PUBLISH_LISTINGS to false', () => {
  const out = execFileSync(
    process.execPath,
    [
      '-e',
      "const { config } = require('./dist/config/env.js'); console.log(JSON.stringify({ autoPublish: config.features.autoPublishListings, cors: config.corsOrigin }));",
    ],
    {
      cwd: backendRoot,
      env: { PATH: process.env.PATH, NODE_ENV: 'production', ...VALID_PROD_ENV },
      encoding: 'utf8',
    },
  );
  const parsed = JSON.parse(out.trim());
  assert.equal(parsed.autoPublish, false);
  assert.equal(parsed.cors, VALID_PROD_ENV.CORS_ORIGIN);
});

test('env validation: rejects identical JWT_SECRET and JWT_REFRESH_SECRET in production', () => {
  assert.throws(() =>
    runEnvCheck({ ...VALID_PROD_ENV, JWT_REFRESH_SECRET: VALID_PROD_ENV.JWT_SECRET }),
  );
});

test('env validation: rejects derived _refresh secret in production', () => {
  assert.throws(() =>
    runEnvCheck({
      ...VALID_PROD_ENV,
      JWT_REFRESH_SECRET: `${VALID_PROD_ENV.JWT_SECRET}_refresh`,
    }),
  );
});

test('env validation: rejects wildcard CORS_ORIGIN in production', () => {
  assert.throws(() => runEnvCheck({ ...VALID_PROD_ENV, CORS_ORIGIN: '*' }));
});

test('env validation: rejects missing Cloudinary credentials in production', () => {
  assert.throws(() => runEnvCheck({ ...VALID_PROD_ENV, CLOUDINARY_API_SECRET: '' }));
});

test('env validation: rejects missing SMS credentials in production', () => {
  assert.throws(() => runEnvCheck({ ...VALID_PROD_ENV, AFROMESSAGE_API_TOKEN: '' }));
});

test('env validation: rejects localhost MongoDB URI in production', () => {
  assert.throws(() =>
    runEnvCheck({ ...VALID_PROD_ENV, MONGODB_URI: 'mongodb://localhost:27017/betora' }),
  );
});

test('file-signature: validates genuine headers and rejects spoofed payloads', () => {
  const {
    detectFileKind,
    isValidImageBuffer,
    isValidDocumentBuffer,
    isValidVideoBuffer,
  } = require('../dist/utils/file-signature');

  const jpeg = Buffer.from([0xff, 0xd8, 0xff, 0xe0, 0, 0, 0, 0, 0, 0, 0, 0]);
  const png = Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 0, 0, 0, 0]);
  const pdf = Buffer.from('%PDF-1.7\n1 0 obj\n', 'ascii');
  const mp4 = Buffer.from([0, 0, 0, 24, 0x66, 0x74, 0x79, 0x70, 0x69, 0x73, 0x6f, 0x6d]);
  const spoofed = Buffer.from('<script>alert(1)</script>', 'utf8');

  assert.equal(detectFileKind(jpeg), 'jpeg');
  assert.equal(detectFileKind(png), 'png');
  assert.equal(detectFileKind(pdf), 'pdf');
  assert.equal(detectFileKind(mp4), 'mp4');
  assert.equal(detectFileKind(spoofed), null);

  assert.equal(isValidImageBuffer(jpeg), true);
  assert.equal(isValidImageBuffer(pdf), false);
  assert.equal(isValidImageBuffer(spoofed), false);

  assert.equal(isValidDocumentBuffer(pdf), true);
  assert.equal(isValidDocumentBuffer(png), true);
  assert.equal(isValidDocumentBuffer(mp4), false);

  assert.equal(isValidVideoBuffer(mp4), true);
  assert.equal(isValidVideoBuffer(jpeg), false);
  assert.equal(isValidVideoBuffer(spoofed), false);
});

test('jwt utilities: access and refresh tokens are separate and reject cross-verification', () => {
  const {
    generateAccessToken,
    generateRefreshToken,
    verifyAccessToken,
    verifyRefreshToken,
  } = require('../dist/utils/jwt');

  const access = generateAccessToken({ id: '507f1f77bcf86cd799439011', role: 'TENANT' });
  const refresh = generateRefreshToken({ id: '507f1f77bcf86cd799439011', role: 'TENANT' });

  assert.ok(verifyAccessToken(access));
  assert.ok(verifyRefreshToken(refresh));
  assert.equal(verifyAccessToken(refresh), null);
  assert.equal(verifyRefreshToken(access), null);
  assert.equal(verifyAccessToken('not-a-valid-jwt'), null);

  const forged = jwt.sign({ id: '507f1f77bcf86cd799439011', role: 'ADMIN' }, 'wrong-secret');
  assert.equal(verifyAccessToken(forged), null);
});

test('HTTP security: protected routes reject unauthenticated requests and 404 hides internals', async () => {
  process.env.NODE_ENV = 'test';
  const app = require('../dist/app').default;
  const server = app.listen(0);
  await new Promise((resolve) => server.once('listening', resolve));
  const { port } = server.address();
  const baseUrl = `http://127.0.0.1:${port}`;

  try {
    // Public root
    const rootRes = await fetch(`${baseUrl}/`);
    assert.equal(rootRes.status, 200);
    const rootJson = await rootRes.json();
    assert.equal(rootJson.name, 'BETORA REST API');
    assert.ok(rootRes.headers.get('x-request-id'));

    // Protected endpoints must return 401 without Bearer token
    for (const [method, endpoint] of [
      ['GET', '/api/admin/dashboard'],
      ['GET', '/api/admin/audit-logs'],
      ['GET', '/api/admin/inquiries'],
      ['PATCH', '/api/admin/inquiries/507f1f77bcf86cd799439011/status'],
      ['GET', '/api/admin/locations'],
      ['POST', '/api/admin/locations'],
      ['PATCH', '/api/admin/locations/507f1f77bcf86cd799439011'],
      ['DELETE', '/api/admin/locations/507f1f77bcf86cd799439011'],
      ['GET', '/api/admin/amenities'],
      ['POST', '/api/admin/amenities'],
      ['PATCH', '/api/admin/amenities/507f1f77bcf86cd799439011'],
      ['DELETE', '/api/admin/amenities/507f1f77bcf86cd799439011'],
      ['PATCH', '/api/admin/properties/507f1f77bcf86cd799439011'],
      ['POST', '/api/admin/notifications/send'],
      ['GET', '/api/admin/agent-applications/507f1f77bcf86cd799439011/document'],
      ['POST', '/api/properties'],
      ['POST', '/api/upload/image'],
      ['POST', '/api/upload/video/signature'],
      ['POST', '/api/upload/document'],
      ['GET', '/api/properties/my-properties'],
      ['GET', '/api/agent-applications/me'],
    ]) {
      const res = await fetch(`${baseUrl}${endpoint}`, { method });
      assert.equal(res.status, 401, `Expected 401 for ${method} ${endpoint}, got ${res.status}`);
    }

    // Unknown route returns clean 404 JSON without stack trace
    const notFound = await fetch(`${baseUrl}/api/v1/does-not-exist`);
    assert.equal(notFound.status, 404);
    const nfJson = await notFound.json();
    assert.equal(nfJson.success, false);
    assert.equal(nfJson.stack, undefined);

    // X-Powered-By header must be stripped
    assert.equal(rootRes.headers.get('x-powered-by'), null);

    // Health endpoint reports degraded (503) when DB is disconnected
    const healthRes = await fetch(`${baseUrl}/api/health`);
    assert.equal(healthRes.status, 503);
    const healthJson = await healthRes.json();
    assert.equal(healthJson.database, 'disconnected');

    // NoSQL operator & prototype-pollution sanitizer strips dangerous keys
    const { sanitizeRequest } = require('../dist/middleware/sanitize.middleware');
    const fakeReq = {
      body: {
        title: 'Safe',
        $where: '1 == 1',
        nested: { $ne: null, 'a.b': 'dot', ok: 1 },
        constructor: { prototype: { polluted: true } },
      },
      query: { city: 'Addis', $gt: '0' },
    };
    sanitizeRequest(fakeReq, {}, () => {});
    assert.equal(fakeReq.body.title, 'Safe');
    assert.equal('$where' in fakeReq.body, false);
    assert.equal('$ne' in fakeReq.body.nested, false);
    assert.equal('a.b' in fakeReq.body.nested, false);
    assert.equal(fakeReq.body.nested.ok, 1);
    assert.equal(Object.prototype.hasOwnProperty.call(fakeReq.body, 'constructor'), false);
    assert.equal(fakeReq.query.city, 'Addis');
    assert.equal('$gt' in fakeReq.query, false);
  } finally {
    await new Promise((resolve) => server.close(resolve));
  }
});
