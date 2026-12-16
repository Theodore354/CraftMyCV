const test = require('node:test');
const assert = require('node:assert/strict');
const { authorizeAi } = require('../lib/ai_access.js');

const verify = async () => ({ uid: 'test-user', provider: 'password' });
const allow = async (uid) => {
  assert.equal(uid, 'test-user');
  return true;
};
const notCalled = async () => { assert.fail('Unexpected side effect'); };

test('disabled and signed-out requests do not reach the allowance check', async () => {
  assert.equal((await authorizeAi(false, 'Bearer fixture', notCalled, notCalled)).status, 503);
  assert.equal((await authorizeAi(true, undefined, notCalled, notCalled)).status, 401);
});

test('invalid or anonymous sessions are refused before consuming allowance', async () => {
  assert.equal((await authorizeAi(true, 'Bearer fixture', async () => { throw Error(); }, notCalled)).status, 401);
  assert.equal((await authorizeAi(true, 'Bearer fixture', async () => ({uid:'test-user', provider:'anonymous'}), notCalled)).status, 403);
});

test('allowance uses the verified user and fails closed', async () => {
  assert.equal((await authorizeAi(true, 'Bearer fixture', verify, allow)).allowed, true);
  assert.equal((await authorizeAi(true, 'Bearer fixture', verify, async () => false)).status, 429);
  assert.equal((await authorizeAi(true, 'Bearer fixture', verify, async () => { throw Error(); })).status, 503);
});
