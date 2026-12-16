const assert = require("node:assert/strict");
const { test } = require("node:test");
const { deleteOwnAccount } = require("../lib/account_deletion.js");

const now = 2_000;
const passwordUser = { uid: "caller", provider: "password", authTime: now };

function fake({ verified = passwordUser, failData = false } = {}) {
  const calls = [];
  const run = (token) => deleteOwnAccount(
    token,
    async () => { if (!verified) throw Error(); return verified; },
    async (uid) => calls.push(["lock", uid]),
    async (uid) => { calls.push(["data", uid]); if (failData) throw Error(); },
    async (uid) => calls.push(["auth", uid]),
    now,
  );
  return { calls, run };
}

test("requires a valid token before touching any account", async () => {
  const fakeRequest = fake({ verified: null });
  assert.equal(await fakeRequest.run(undefined), 401);
  assert.equal(await fakeRequest.run("Bearer rejected"), 401);
  assert.deepEqual(fakeRequest.calls, []);
});

test("rejects anonymous, stale and future sign-ins", async () => {
  for (const verified of [
    { ...passwordUser, provider: "anonymous" },
    { ...passwordUser, authTime: now - 301 },
    { ...passwordUser, authTime: now + 31 },
  ]) {
    const request = fake({ verified });
    assert.equal(await request.run("Bearer token"), 403);
    assert.deepEqual(request.calls, []);
  }
});

test("only mutates the verified caller account, in safe order", async () => {
  const request = fake();
  assert.equal(await request.run("Bearer token"), 200);
  assert.deepEqual(request.calls, [["lock", "caller"], ["data", "caller"], ["auth", "caller"]]);
});

test("preserves authentication if data cleanup failed", async () => {
  const request = fake({ failData: true });
  assert.equal(await request.run("Bearer token"), 503);
  assert.deepEqual(request.calls, [["lock", "caller"], ["data", "caller"]]);
});
