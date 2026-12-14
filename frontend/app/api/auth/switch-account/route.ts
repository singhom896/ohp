import { NextResponse } from "next/server";
import { cookies } from "next/headers";
import { backendFetch } from "@/lib/api/backend";
import { clientIp } from "@/lib/api/client-ip";
import type { TokenData } from "@/lib/api/types";
import { readSession, sessionStarted } from "@/lib/auth/session";

/**
 * POST /api/auth/switch-account  { account_id }
 * An Individual Artist and the Artist Groups it owns share one login: Laravel
 * revokes the current token and issues one for the chosen account, which
 * replaces the session cookie (same "remember me" as the login).
 */
export async function POST(request: Request) {
  const session = readSession(await cookies());
  if (!session.token) {
    return NextResponse.json({ success: false, message: "Not logged in.", code: "unauthenticated" }, { status: 401 });
  }

  const input = await request.json().catch(() => ({}));
  const result = await backendFetch<TokenData>("/auth/switch-account", {
    method: "POST",
    token: session.token,
    body: { account_id: Number(input.account_id) },
    headers: { "User-Agent": request.headers.get("user-agent") ?? "" },
    clientIp: clientIp(request.headers),
  });

  if (!result.body.success) {
    return NextResponse.json(result.body, { status: result.status, headers: { "Cache-Control": "no-store" } });
  }

  return sessionStarted(result.body.data, result.body.message, session.remember);
}
