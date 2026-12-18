// Social media links of Engagement Partners (registration + Update Profile) and
// artists (Update Profile). Mirrors App\Support\SocialLinks on the backend. Links
// are added one by one: pick a platform, then enter a handle
// (@name, where the platform has handles) or a full URL on that platform.
// "other" takes any http(s) link.

import { envNumber } from "@/lib/site";

export type SocialPlatform = {
  key: string;
  label: string;
  icon: string;
  color: string; // brand colour
  placeholder: string;
  hosts: string[]; // empty = any host
  handle: string | null; // @name accepted: start of its profile URL (as in SocialLinks::PLATFORMS)
};

export const SOCIAL_PLATFORMS: SocialPlatform[] = [
  { key: "facebook", label: "Facebook", icon: "bi-facebook", color: "#1877f2", placeholder: "@page or https://facebook.com/page", hosts: ["facebook.com", "fb.com", "fb.me"], handle: "https://www.facebook.com/" },
  { key: "instagram", label: "Instagram", icon: "bi-instagram", color: "#d62976", placeholder: "@handle or https://instagram.com/handle", hosts: ["instagram.com", "instagr.am"], handle: "https://www.instagram.com/" },
  { key: "twitter", label: "X (Twitter)", icon: "bi-twitter-x", color: "#14171a", placeholder: "@handle or https://x.com/handle", hosts: ["x.com", "twitter.com"], handle: "https://x.com/" },
  { key: "youtube", label: "YouTube", icon: "bi-youtube", color: "#e02020", placeholder: "@channel or https://youtube.com/@channel", hosts: ["youtube.com", "youtu.be"], handle: "https://www.youtube.com/@" },
  { key: "linkedin", label: "LinkedIn", icon: "bi-linkedin", color: "#0a66c2", placeholder: "https://linkedin.com/company/name", hosts: ["linkedin.com", "lnkd.in"], handle: "https://www.linkedin.com/in/" },
  { key: "threads", label: "Threads", icon: "bi-threads", color: "#14171a", placeholder: "@handle or https://threads.net/@handle", hosts: ["threads.net", "threads.com"], handle: "https://www.threads.net/@" },
  { key: "whatsapp", label: "WhatsApp", icon: "bi-whatsapp", color: "#1fa855", placeholder: "https://wa.me/91XXXXXXXXXX or channel link", hosts: ["wa.me", "whatsapp.com"], handle: null },
  { key: "telegram", label: "Telegram", icon: "bi-telegram", color: "#229ed9", placeholder: "@channel or https://t.me/channel", hosts: ["t.me", "telegram.me"], handle: "https://t.me/" },
  { key: "pinterest", label: "Pinterest", icon: "bi-pinterest", color: "#bd081c", placeholder: "@name or https://pinterest.com/name", hosts: ["pinterest.com", "pinterest.co.in", "pin.it"], handle: "https://www.pinterest.com/" },
  { key: "snapchat", label: "Snapchat", icon: "bi-snapchat", color: "#c9a400", placeholder: "@name or https://snapchat.com/add/name", hosts: ["snapchat.com"], handle: "https://www.snapchat.com/add/" },
  { key: "spotify", label: "Spotify", icon: "bi-spotify", color: "#17a34a", placeholder: "https://open.spotify.com/...", hosts: ["spotify.com", "spotify.link"], handle: null },
  { key: "soundcloud", label: "SoundCloud", icon: "bi-cloud", color: "#f26f23", placeholder: "@name or https://soundcloud.com/name", hosts: ["soundcloud.com"], handle: "https://soundcloud.com/" },
  { key: "vimeo", label: "Vimeo", icon: "bi-vimeo", color: "#1597c9", placeholder: "@name or https://vimeo.com/name", hosts: ["vimeo.com"], handle: "https://vimeo.com/" },
  { key: "other", label: "Other", icon: "bi-link-45deg", color: "#7c1d3e", placeholder: "https://", hosts: [], handle: null },
];

/** Maximum number of social media links per profile: the same as PROFILE_MAX_SOCIAL_LINKS in backend/.env. */
export const SOCIAL_MAX = envNumber(process.env.NEXT_PUBLIC_MAX_SOCIAL_LINKS, 15);

export type SocialLink = { platform: string; value: string };

export const socialPlatform = (key: string) => SOCIAL_PLATFORMS.find((p) => p.key === key);

/** Error message for one row, or undefined when it is valid (a blank value is skipped on save). */
export function socialError(platform: string, value: string): string | undefined {
  const v = value.trim();
  const p = socialPlatform(platform);
  if (!p) return v ? "Please select the social media platform." : undefined;
  if (!v) return undefined;
  const message = p.key === "other"
    ? "Enter a full link starting with https://."
    : p.handle
      ? `Enter your ${p.label} handle (e.g. @name) or your ${p.label} link starting with https://.`
      : `Enter a ${p.label} link starting with https://.`;
  if (v.length > 255) return message;
  if (p.handle && /^@?[A-Za-z0-9._-]{1,100}$/.test(v)) return undefined;
  try {
    const u = new URL(v);
    const host = u.hostname.toLowerCase();
    const ok = (u.protocol === "https:" || u.protocol === "http:") && host.includes(".")
      && (p.hosts.length === 0 || p.hosts.some((h) => host === h || host.endsWith(`.${h}`)));
    return ok ? undefined : message;
  } catch {
    return message;
  }
}

/** Page a valid row points to: its link, or the profile of its handle. Null when blank. */
export function socialUrl({ platform, value }: SocialLink): string | null {
  const v = value.trim();
  if (/^https?:\/\//i.test(v)) return v;
  const base = socialPlatform(platform)?.handle;
  return v && base ? base + v.replace(/^@/, "") : null;
}

/**
 * Rows as sent to the API (JSON string field `social_links`). Every row is sent
 * so server errors (social_links.{i}.value) line up with the rows on screen;
 * the backend skips rows with a blank value.
 */
export function socialPayload(rows: SocialLink[]): string {
  return JSON.stringify(rows.map((r) => ({ platform: r.platform, value: r.value.trim() })));
}

/** Client-side errors keyed like the API's: `social_links.{i}`. */
export function socialErrors(rows: SocialLink[]): Record<string, string> {
  const out: Record<string, string> = {};
  rows.forEach((r, i) => {
    // Each platform once ("other" may repeat), as the picker offers it.
    const dup = r.platform && r.platform !== "other" && r.value.trim()
      && rows.some((o, j) => j < i && o.platform === r.platform && o.value.trim());
    const m = dup ? `${socialPlatform(r.platform)?.label ?? "This platform"} is already added.` : socialError(r.platform, r.value);
    if (m) out[`social_links.${i}`] = m;
  });
  return out;
}

/** Platform of a plain URL (older artist data), "other" when not recognised. Mirrors SocialLinks::detect. */
export function detectPlatform(url: string): string {
  try {
    const host = new URL(url.trim()).hostname.toLowerCase();
    return SOCIAL_PLATFORMS.find((p) => p.hosts.some((h) => host === h || host.endsWith(`.${h}`)))?.key ?? "other";
  } catch {
    return "other";
  }
}

/** Editor rows from API data: [{platform, value}] or older plain URL strings. */
export function toSocialLinks(value: unknown): SocialLink[] {
  if (!Array.isArray(value)) return [];
  return value.flatMap((x): SocialLink[] => {
    if (typeof x === "string") return x.trim() ? [{ platform: detectPlatform(x), value: x.trim() }] : [];
    if (x && typeof x === "object") {
      const r = x as { platform?: unknown; value?: unknown };
      const value = String(r.value ?? "");
      // Every row needs a known platform: the editor has no other way to pick one.
      return [{ platform: socialPlatform(String(r.platform ?? ""))?.key ?? detectPlatform(value), value }];
    }
    return [];
  });
}
