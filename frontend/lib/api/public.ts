// SERVER-ONLY: public website data from Laravel (no login), cached in Next.js.
//
// `use cache` keeps each result in memory for a few minutes, so visitors do
// not wait for Laravel on every page view. Saving content or menus in the
// admin console clears the "cms" tag right away (app/api/[...path]/route.ts),
// so edits show up on the next page view.
import { cacheLife, cacheTag } from "next/cache";
import { cachedBackendFetch } from "./backend";

export const CMS_TAG = "cms";

export type CmsPage = { slug: string; title: string; content: string; updated_at: string | null };
export type FooterLink = { title: string; url: string; target: "_self" | "_blank" };

/** One active CMS page by slug, or null when it does not exist / is inactive. */
export async function getCmsPage(slug: string): Promise<CmsPage | null> {
  "use cache";
  cacheLife("minutes");
  cacheTag(CMS_TAG);

  const res = await cachedBackendFetch<CmsPage>(`/public/pages/${encodeURIComponent(slug)}`);
  return res.body.success ? res.body.data : null;
}

export type GalleryPhoto = {
  id: number;
  title: string;
  location: string | null;
  type: string | null;
  date: string | null;
  image: string;
};

/** Active photos from CMS Management -> Gallery, in the admin's sort order. Empty when Laravel is down. */
export async function getGallery(limit = 7): Promise<GalleryPhoto[]> {
  "use cache";
  cacheLife("minutes");
  cacheTag(CMS_TAG);

  const res = await cachedBackendFetch<{ items: GalleryPhoto[] }>("/public/gallery", { search: `?limit=${limit}` });
  return res.body.success ? res.body.data.items : [];
}

export type HomeBanner = { id: number; title: string | null; image: string };

/** Active home page banners from CMS Management -> Banners. Empty when none / Laravel is down. */
export async function getBanners(): Promise<HomeBanner[]> {
  "use cache";
  cacheLife("minutes");
  cacheTag(CMS_TAG);

  const res = await cachedBackendFetch<{ items: HomeBanner[] }>("/public/banners");
  return res.body.success ? res.body.data.items : [];
}

/** Header drop-down text and icon (Administration -> Menus): a child's line, or a parent's introduction. */
type MenuText = { description?: string | null; icon?: string | null };
export type MenuEntry = FooterLink & MenuText & { children: (FooterLink & MenuText)[] };

/** Header menu from Administration -> Menus ("Main Menu"). Empty when Laravel is down. */
export async function getMainMenu(): Promise<MenuEntry[]> {
  "use cache";
  cacheLife("minutes");
  cacheTag(CMS_TAG);

  const res = await cachedBackendFetch<{ items: MenuEntry[] }>("/public/main-menu");
  return res.body.success ? res.body.data.items : [];
}

/** Footer menu items from the CMS (Menus module, "Footer Menu"). Empty when Laravel is down. */
export async function getFooterLinks(): Promise<FooterLink[]> {
  return (await getFooterData()).links;
}

/** Date (YYYY-MM-DD) of the latest change to website content, for the footer. */
export async function getSiteLastUpdated(): Promise<string | null> {
  return (await getFooterData()).last_updated;
}

/** Footer menu tree (Administration -> Menus, "Footer Menu"): a menu with children is a column. */
export async function getFooterMenu(): Promise<MenuEntry[]> {
  return (await getFooterData()).items;
}

type FooterData = { items: MenuEntry[]; links: FooterLink[]; last_updated: string | null };

async function getFooterData(): Promise<FooterData> {
  "use cache";
  cacheLife("minutes");
  cacheTag(CMS_TAG);

  const res = await cachedBackendFetch<Partial<FooterData>>("/public/footer-links");
  const d = res.body.success ? res.body.data : {};
  return { items: d.items ?? [], links: d.links ?? [], last_updated: d.last_updated ?? null };
}

export type HomeData = {
  stats: { artists: number; verified: number; opportunities: number; performances: number; partners: number; states: number };
  categories: { id: number; name: string; artists: number }[];
  zccs: { code: string; name: string; headquarters: string; states: string[] }[];
};

/** Live home page figures (GET /public/home, cached 5 min in Laravel too). Null when Laravel is down. */
export async function getHomeData(): Promise<HomeData | null> {
  "use cache";
  cacheLife("minutes");
  cacheTag(CMS_TAG);

  const res = await cachedBackendFetch<HomeData>("/public/home");
  return res.body.success ? res.body.data : null;
}

export type Announcement = {
  id: number;
  title: string;
  /** Details as CKEditor HTML (sanitised by CmsHtml when shown). */
  body: string | null;
  /** Plain-text summary of the details, for lists. */
  summary: string | null;
  link_url: string | null;
  attachment: string | null;
  date: string;
  /** Shown until this date (null = no end date). */
  until: string | null;
  /** "Ministry of Culture" or the ZCC's name and headquarters. */
  posted_by: string;
  posted_code: string | null;
  is_new: boolean;
};

/**
 * Published announcements of the Ministry and the ZCCs (GET /public/announcements),
 * newest first: the latest 12 for the home page ticker, or all for /announcements.
 */
export async function getAnnouncements(all = false): Promise<Announcement[]> {
  "use cache";
  cacheLife("minutes");
  cacheTag(CMS_TAG);

  const res = await cachedBackendFetch<{ items: Announcement[] }>(`/public/announcements${all ? "?all=1" : ""}`);
  return res.body.success ? res.body.data.items ?? [] : [];
}

/** One published announcement (detail page), or null when it is not (or no longer) published. */
export async function getAnnouncement(id: number): Promise<Announcement | null> {
  "use cache";
  cacheLife("minutes");
  cacheTag(CMS_TAG);

  const res = await cachedBackendFetch<{ item: Announcement }>(`/public/announcements/${id}`);
  return res.body.success ? res.body.data.item : null;
}
