import type { NextConfig } from "next";

const nextConfig: NextConfig = {
  /* config options here */
  // `next dev` only serves its client scripts (/_next/*, HMR) to localhost by
  // default. Without this, opening the site via the LAN IP renders the HTML but
  // never hydrates, so onClick handlers (e.g. the /register cards) do nothing.
  // Dev-only; ignored by `next build` / `next start`.
  allowedDevOrigins: ["192.168.56.1", "192.168.*.*", "10.*.*.*"],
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
