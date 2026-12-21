import { NextResponse } from "next/server";
import { backendFetch } from "@/lib/api/backend";
import { clientIp } from "@/lib/api/client-ip";

/** Fields Laravel's AuthController::register accepts (anything else is dropped). */
const FIELDS = [
  "account_type",
  "first_name",
  "last_name",
  "group_name",
  "organisation_name",
  "organisation_type",
  "partner_type",
  "address",
  "designation",
  // Engagement Partner organisation profile (captured at sign-up).
  "description",
  "official_email",
  "contact_number",
  "website",
  "social_links", // JSON string: [{ platform, value }, ...]
  "state_id",
  "district_id",
  "city",
  "pincode",
  "mobile",
  "email",
  "email_otp_token",
  "mobile_otp_token",
  "password",
  "password_confirmation",
  "declaration",
  "terms",
  "privacy",
  "public_profile",
  "captcha",
  "captcha_key",
] as const;

/** Engagement Partner uploads (multipart only). */
const FILES = ["logo"] as const;

/**
 * POST /api/auth/register - passes the registration through to Laravel.
 * JSON, or multipart/form-data when a partner attaches a logo.
 */
export async function POST(request: Request) {
  let body: Record<string, unknown> | FormData;

  if ((request.headers.get("content-type") ?? "").includes("multipart/form-data")) {
    const input = await request.formData().catch(() => new FormData());
    const fd = new FormData();
    for (const f of FIELDS) {
      const v = input.get(f);
      if (typeof v === "string") fd.append(f, v);
    }
    for (const f of FILES) {
      const v = input.get(f);
      if (v instanceof File && v.size > 0) fd.append(f, v, v.name);
    }
    body = fd;
  } else {
    const input = await request.json().catch(() => ({}));
    body = Object.fromEntries(FIELDS.filter((f) => input[f] !== undefined).map((f) => [f, input[f]]));
  }

  const result = await backendFetch("/auth/register", { method: "POST", body, clientIp: clientIp(request.headers) });

  return NextResponse.json(result.body, { status: result.status });
}
