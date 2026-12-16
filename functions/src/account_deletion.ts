// Boundary for irreversible account removal. Never accept a target UID from the body.
export type VerifiedAccount = { uid: string; provider: string; authTime: number };

export async function deleteOwnAccount(
  authorization: string | undefined,
  verify: (token: string) => Promise<VerifiedAccount>,
  lockWrites: (uid: string) => Promise<unknown>,
  removeData: (uid: string) => Promise<unknown>,
  removeAccount: (uid: string) => Promise<unknown>,
  now = Math.floor(Date.now() / 1000),
): Promise<200 | 401 | 403 | 503> {
  const token = /^Bearer ([^\s]+)$/.exec(authorization ?? "")?.[1];
  if (!token) return 401;
  let account: VerifiedAccount;
  try {
    account = await verify(token);
  } catch {
    return 401;
  }
  if (!account.uid || account.provider !== "password" ||
      !Number.isInteger(account.authTime) ||
      account.authTime > now + 30 || now - account.authTime > 300) {
    return 403;
  }
  try {
    await lockWrites(account.uid);
    await removeData(account.uid);
    await removeAccount(account.uid);
    return 200;
  } catch {
    // Keep the Auth user until data removal succeeded so a retry can authenticate.
    return 503;
  }
}
