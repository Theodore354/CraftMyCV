export type AiIdentity = { uid: string; provider?: string };
type Verify = (token: string) => Promise<AiIdentity>;
type Consume = (uid: string) => Promise<boolean>;

export type AccessDecision =
  | { allowed: true }
  | { allowed: false; status: 401 | 403 | 429 | 503; error: string };

export async function authorizeAi(
  available: boolean,
  authorization: string | undefined,
  verify: Verify,
  consume: Consume
): Promise<AccessDecision> {
  if (!available) {
    return { allowed: false, status: 503, error: "AI is not enabled" };
  }

  const token = /^Bearer ([^\s]+)$/i.exec(authorization || "")?.[1];
  if (!token || token.length > 4096) {
    return { allowed: false, status: 401, error: "Sign-in required" };
  }

  let user: AiIdentity;
  try {
    user = await verify(token);
  } catch {
    return { allowed: false, status: 401, error: "Sign-in required" };
  }

  if (!user.uid || !user.provider || user.provider === "anonymous") {
    return { allowed: false, status: 403, error: "Sign-in required" };
  }

  try {
    if (!(await consume(user.uid))) {
      return { allowed: false, status: 429, error: "Daily AI limit reached" };
    }
    return { allowed: true };
  } catch {
    return { allowed: false, status: 503, error: "AI unavailable" };
  }
}
