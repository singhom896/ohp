// Navigation content for the public site (header mega menus, top links, footer).
// Keeping it as data means the Navbar/Footer components stay markup-only.

/** desc / icon: header drop-down text of a child menu, from Administration -> Menus. */
export type NavLink = { href: string; label: string; external?: boolean; desc?: string; icon?: string };
/** A drop-down heading; desc / icon: its introduction in the header mega menu. */
export type NavItem = NavLink | { id: string; label: string; children: NavLink[]; desc?: string; icon?: string };

/**
 * Menu URLs that this site serves at a different address. Every other menu URL
 * is used as-is; these pages exist with the same URL as on the Laravel site:
 * /artist-list, /art-forms, /announcements, /faq, /gallery, /events (app/(site)/...).
 * Add a row here when an admin menu points to a page this site lacks.
 */
const MENU_URL_ALIASES: Record<string, string> = {
  "/artist-registration": "/register",
};

/** A menu URL as this site serves it; null for "#" / empty (a drop-down heading). */
export function resolveMenuHref(url: string): string | null {
  const u = url.trim();
  if (!u || u === "#") return null;
  if (/^https?:\/\//i.test(u)) return u;
  const path = u.startsWith("/") ? u : `/${u}`;
  return MENU_URL_ALIASES[path.replace(/\/+$/, "") || "/"] ?? path;
}

// ---------------------------------------------------------------- mega menu

/**
 * Icon and description for a link in the header mega menu. Both come from
 * Administration -> Menus (child menu: Description, Icon). Without an icon set
 * there, one is picked from the menu title; without a description, none is shown.
 */
export function megaLinkInfo(link: NavLink): { icon: string; desc: string } {
  const desc = link.desc?.trim() ?? "";
  if (link.icon && /^bi-[a-z0-9-]+$/.test(link.icon)) return { icon: link.icon, desc };
  const l = link.label.toLowerCase();
  const icon = l.includes("photo") || l.includes("video") || l.includes("gallery") ? "bi-images"
    : l.includes("event") ? "bi-calendar-event"
    : l.includes("news") || l.includes("bulletin") ? "bi-newspaper"
    : l.includes("document") || l.includes("publication") ? "bi-file-earmark-text"
    : l.includes("policy") || l.includes("terms") ? "bi-shield-check"
    : l.includes("workshop") ? "bi-easel"
    : l.includes("faq") || l.includes("question") ? "bi-question-circle"
    : l.includes("about") ? "bi-info-circle"
    : link.external ? "bi-box-arrow-up-right"
    : "bi-arrow-right-circle";
  return { icon, desc };
}

/**
 * Header menu used while the CMS menu loads, or when Laravel is unreachable.
 * The live menu comes from Administration -> Menus ("Main Menu"): see
 * components/site/MainNav.tsx.
 */
export const mainNav: NavItem[] = [
  { href: "/", label: "Home" },
  { href: "/about-us", label: "About Us" },
  { href: "/contact-us", label: "Contact Us" },
];

/**
 * CMS menu URLs that the Laravel site serves as its own pages but this site
 * shows as CMS content pages (next.config.ts rewrites them to /content/<slug>).
 */
export const CMS_PAGE_ALIASES = ["/about-us", "/contact-us", "/help-centre", "/faq"];
