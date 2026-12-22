// Names and public settings of the website, from frontend/.env.local. Each line
// shows the default used when the key is missing. NEXT_PUBLIC_ values are built into
// the page code: restart `npm run dev`, or build again, after a change.
// Emails and SMS take the same names from backend/.env (PORTAL_NAME ...).
//
// Limits (OTP time, awards, bookings ...) are not here: they come from the API,
// see backend/config/portal.php.

export const SITE_NAME = process.env.NEXT_PUBLIC_SITE_NAME || "Opportunity Hub";
/**
 * Tagline lines for the header. A <br> in NEXT_PUBLIC_SITE_TAGLINE sets the break;
 * without one, a tagline longer than 24 characters is split in two at the space
 * nearest its middle.
 */
export const SITE_TAGLINE_LINES = splitTagline(process.env.NEXT_PUBLIC_SITE_TAGLINE || "For Indian Artists");

function splitTagline(text: string): string[] {
  const lines = text.split(/<br\s*\/?>/i).map((s) => s.trim()).filter(Boolean);
  if (lines.length !== 1 || lines[0].length <= 24) return lines;
  const line = lines[0];
  const middle = line.length / 2;
  let cut = -1;
  for (let i = line.indexOf(" "); i !== -1; i = line.indexOf(" ", i + 1)) {
    if (cut === -1 || Math.abs(i - middle) < Math.abs(cut - middle)) cut = i;
  }
  return cut === -1 ? lines : [line.slice(0, cut).trim(), line.slice(cut + 1).trim()];
}
/** The tagline on one line, for titles and captions. */
export const SITE_TAGLINE = SITE_TAGLINE_LINES.join(" ");
export const MINISTRY_NAME = process.env.NEXT_PUBLIC_MINISTRY_NAME || "Ministry of Culture";
export const MINISTRY_NAME_HI = process.env.NEXT_PUBLIC_MINISTRY_NAME_HI || "संस्कृति मंत्रालय";
export const GOVERNMENT_NAME = process.env.NEXT_PUBLIC_GOVERNMENT_NAME || "Government of India";
export const GOVERNMENT_NAME_HI = process.env.NEXT_PUBLIC_GOVERNMENT_NAME_HI || "भारत सरकार";

/** BHASHINI language picker script. */
export const BHASHINI_SCRIPT_URL =
  process.env.NEXT_PUBLIC_BHASHINI_SCRIPT_URL || "https://translation-plugin.bhashini.co.in/v3/website_translation_utility.js";

/** A number from the environment; the default when it is missing, not a number or below 1. */
export function envNumber(value: string | undefined, fallback: number): number {
  const n = Number(value);
  return Number.isFinite(n) && n >= 1 ? n : fallback;
}

/** How long the browser waits for an API answer. */
export const API_TIMEOUT_MS = envNumber(process.env.NEXT_PUBLIC_API_TIMEOUT_SECONDS, 60) * 1000;
/** How often the unread notifications count in the header is refreshed. */
export const NOTIFICATION_POLL_MS = envNumber(process.env.NEXT_PUBLIC_NOTIFICATION_POLL_SECONDS, 120) * 1000;
