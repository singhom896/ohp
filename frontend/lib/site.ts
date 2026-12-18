// Names and public settings of the website, from frontend/.env.local. Each line
// shows the default used when the key is missing. NEXT_PUBLIC_ values are built into
// the page code: restart `npm run dev`, or build again, after a change.
// Emails and SMS take the same names from backend/.env (PORTAL_NAME ...).
//
// Limits (OTP time, awards, bookings ...) are not here: they come from the API,
// see backend/config/portal.php.

export const SITE_NAME = process.env.NEXT_PUBLIC_SITE_NAME || "Opportunity Hub";
export const SITE_TAGLINE = process.env.NEXT_PUBLIC_SITE_TAGLINE || "For Indian Artists";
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
