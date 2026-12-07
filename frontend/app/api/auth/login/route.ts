import { NextResponse } from "next/server";
import { backendFetch } from "@/lib/api/backend";
import { clientIp } from "@/lib/api/client-ip";
import type { TokenData, TwoFactorChallenge } from "@/lib/api/types";
import { sessionStarted } from "@/lib/auth/session";

/**
 * POST /api/auth/login  { login, password, remember, captcha, captcha_key }
 * Logs in against Laravel and stores the JWT in an httpOnly cookie.
 * The token itself is never returned to the browser.
 *
 * Two-step login (2FA) on: Laravel returns { two_factor } instead of a token;
 * it is passed through and the login is completed by /api/auth/login/two-factor.
 */
export async function POST(request: Request) {
  const input = await request.json().catch(() => ({}));

  const result = await backendFetch<TokenData | { two_factor: TwoFactorChallenge }>("/auth/login", {
    method: "POST",
    body: { login: input.login, password: input.password, captcha: input.captcha, captcha_key: input.captcha_key },
    headers: { "User-Agent": request.headers.get("user-agent") ?? "" },
    clientIp: clientIp(request.headers),
  });

  if (!result.body.success) {
    return NextResponse.json(result.body, { status: result.status });
  }

  const data = result.body.data;
  if ("two_factor" in data) {
    const res = NextResponse.json({ success: true, message: result.body.message, data: { two_factor: data.two_factor } });
    res.headers.set("Cache-Control", "no-store");
    return res;
  }

  return sessionStarted(data, result.body.message, input.remember === true);
}
