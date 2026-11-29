// Engagement Partner social media links (registration + Update Profile).
// Mirrors EngagementPartnerProfile::SOCIAL on the backend: each field takes a
// handle (@name) or a full URL on one of that platform's hosts.

export const SOCIAL_FIELDS = [
  { key: "facebook", label: "Facebook", icon: "bi-facebook", placeholder: "@page or https://facebook.com/page", hosts: ["facebook.com", "fb.com", "fb.me"] },
  { key: "instagram", label: "Instagram", icon: "bi-instagram", placeholder: "@handle or https://instagram.com/handle", hosts: ["instagram.com", "instagr.am"] },
  { key: "twitter", label: "X (Twitter)", icon: "bi-twitter-x", placeholder: "@handle or https://x.com/handle", hosts: ["x.com", "twitter.com"] },
  { key: "youtube", label: "YouTube", icon: "bi-youtube", placeholder: "@channel or https://youtube.com/@channel", hosts: ["youtube.com", "youtu.be"] },
] as const;

export type SocialKey = (typeof SOCIAL_FIELDS)[number]["key"];

/** Error message for an invalid value, or undefined when blank / valid. */
export function socialError(key: SocialKey, value: string): string | undefined {
  const v = value.trim();
  if (!v) return undefined;
  const f = SOCIAL_FIELDS.find((s) => s.key === key)!;
  const message = `Enter your ${f.label} handle (e.g. @name) or a ${f.label} link starting with https://.`;
  if (v.length > 255) return message;
  if (/^@?[A-Za-z0-9._-]{1,100}$/.test(v)) return undefined;
  try {
    const u = new URL(v);
    const host = u.hostname.toLowerCase();
    const ok = (u.protocol === "https:" || u.protocol === "http:") && f.hosts.some((h) => host === h || host.endsWith(`.${h}`));
    return ok ? undefined : message;
  } catch {
    return message;
  }
}
