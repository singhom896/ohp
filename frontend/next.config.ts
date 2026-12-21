import { existsSync, readdirSync } from "node:fs";
import path from "node:path";
import type { NextConfig } from "next";

// URL prefix of the pages after login (lib/console-base.ts). Stop here if it is
// not one plain word or would hide a page of the public site.
const consoleBase = (process.env.NEXT_PUBLIC_CONSOLE_BASE || "admin").trim().replace(/^\/+|\/+$/g, "");
const siteDir = path.join(process.cwd(), "app", "(site)");
const taken = ["api", "ministry", "assets", "about-us", "contact-us", "help-centre", "faq", ...(existsSync(siteDir) ? readdirSync(siteDir) : [])];
if (!/^[a-z0-9][a-z0-9-]*$/.test(consoleBase) || taken.includes(consoleBase)) {
  throw new Error(`NEXT_PUBLIC_CONSOLE_BASE="${consoleBase}" cannot be used: use small letters, digits or "-", and not the address of an existing page (${taken.filter((t) => !t.includes(".")).join(", ")}).`);
}

const nextConfig: NextConfig = {
  /* config options here */
  // One self-contained folder (.next/standalone) for servers without internet: npm run build:zip
  output: "standalone",
  // `next dev` only serves its client scripts (/_next/*, HMR) to localhost by
  // default. Without this, opening the site via the LAN IP renders the HTML but
  // never hydrates, so onClick handlers (e.g. the /register cards) do nothing.
  // Dev-only; ignored by `next build` / `next start`.
  // OHP_DEV_ORIGINS in .env.local: hosts or patterns, separated by commas.
  allowedDevOrigins: (process.env.OHP_DEV_ORIGINS || "192.168.*.*,10.*.*.*").split(",").map((h) => h.trim()).filter(Boolean),
  experimental: {
    agentFeedback: true,
  },
  cacheComponents: true,
  partialPrefetching: true,

  // CMS menu URLs (Administration -> Menus) that point at content pages:
  // serve them from the CMS page route so the same menu URL works here and on
  // the Laravel site. See lib/data/site-navigation.ts CMS_PAGE_ALIASES.
  async rewrites() {
    return [
      { source: "/about-us", destination: "/content/about-us" },
      { source: "/contact-us", destination: "/content/contact-us" },
      { source: "/help-centre", destination: "/content/help-centre" },
      { source: "/faq", destination: "/content/faq" },
    ];
  },
};

export default nextConfig;
