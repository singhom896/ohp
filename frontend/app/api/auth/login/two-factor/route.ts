import { NextResponse } from "next/server";
import { backendFetch } from "@/lib/api/backend";
import { clientIp } from "@/lib/api/client-ip";
import type { TokenData } from "@/lib/api/types";
import { sessionStarted } from "@/lib/auth/session";

/**
 * POST /api/auth/login/two-factor  { challenge, otp, remember }
 * Second step of a two-step login: the OTP from /api/auth/login's challenge
 * is checked by Laravel, and the JWT is stored in the httpOnly cookie.
 */
export async function POST(request: Request) {
  const input = await request.json().catch(() => ({}));

  const result = await backendFetch<TokenData>("/auth/login/two-factor", {
    method: "POST",
    body: { challenge: input.challenge, otp: input.otp },
    headers: { "User-Agent": request.headers.get("user-agent") ?? "" },
    clientIp: clientIp(request.headers),
  });

  if (!result.body.success) {
    return NextResponse.json(result.body, { status: result.status });
  }

  return sessionStarted(result.body.data, result.body.message, input.remember === true);
}
