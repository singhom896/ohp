import { NextResponse } from "next/server";
import { backendFetch } from "@/lib/api/backend";
import { clientIp } from "@/lib/api/client-ip";

/** POST /api/auth/login/two-factor/resend  { challenge } - send the login code again. */
export async function POST(request: Request) {
  const input = await request.json().catch(() => ({}));

  const result = await backendFetch("/auth/login/two-factor/resend", {
    method: "POST",
    body: { challenge: input.challenge },
    clientIp: clientIp(request.headers),
  });

  return NextResponse.json(result.body, { status: result.status, headers: { "Cache-Control": "no-store" } });
}
