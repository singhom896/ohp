import Link from "next/link";
import { Suspense } from "react";
import { resolveMenuHref } from "@/lib/data/site-navigation";
import { getFooterMenu, type MenuEntry } from "@/lib/api/public";
import NewsletterForm from "./NewsletterForm";
import VisitorCounter from "./VisitorCounter";

type FooterItem = { label: string; href: string; external: boolean };

/**
 * Footer links from Administration -> Menus ("Footer Menu", in its saved order).
 * A menu with child menus is followed by its children. URLs are the ones set in the admin.
 */
function toLinks(menu: MenuEntry[]): FooterItem[] {
  return menu
    .flatMap((m) => [m, ...m.children])
    .flatMap((m) => {
      const href = resolveMenuHref(m.url);
      return href ? [{ label: m.title, href, external: m.target === "_blank" }] : [];
    });
}

/** Always in the footer, last; a footer menu with this URL in the admin replaces it. */
const SITE_MAP: FooterItem = { label: "Site Map", href: "/site-map", external: false };

/** Used while the CMS menu loads, or if Laravel is unreachable. */
const FALLBACK_LINKS: FooterItem[] = [
  { label: "About Us", href: "/about-us", external: false },
  { label: "Contact Us", href: "/contact-us", external: false },
  { label: "Help Centre", href: "/help-centre", external: false },
  SITE_MAP,
];

/** One heading, links split equally over two columns (the first gets the extra one when the number is odd). */
function FooterMenu({ links }: { links: FooterItem[] }) {
  return (
    <nav className="footer-menu" aria-label="Footer">
      <h4 className="footer-heading">Quick Links</h4>
      <ul className="footer-links" style={{ "--rows": Math.ceil(links.length / 2) } as React.CSSProperties}>
        {links.map((l) => (
          <li key={`${l.label}-${l.href}`}>
            {l.external || /^https?:\/\//i.test(l.href) ? (
              <a href={l.href} target="_blank" rel="noopener noreferrer">{l.label}</a>
            ) : (
              <Link href={l.href}>{l.label}</Link>
            )}
          </li>
        ))}
      </ul>
    </nav>
  );
}

async function LiveMenu() {
  const links = toLinks(await getFooterMenu());
  if (!links.length) return <FooterMenu links={FALLBACK_LINKS} />;
  return <FooterMenu links={links.some((l) => l.href === SITE_MAP.href) ? links : [...links, SITE_MAP]} />;
}

/** Decorative waves: maroon top edge with a gold line. */
function TopWave() {
  return (
    <svg className="footer-wave footer-wave-top" viewBox="0 0 1440 70" preserveAspectRatio="none" aria-hidden="true" focusable="false">
      <path d="M0 0H1440V6C1080 62 360 62 0 6Z" fill="#7a1d3b" />
      <path d="M0 6C360 62 1080 62 1440 6" fill="none" stroke="#d6a648" strokeWidth="2" vectorEffect="non-scaling-stroke" />
    </svg>
  );
}

/** Decorative waves at the bottom: navy hill, gold line, maroon and saffron bands. */
function BottomWave() {
  return (
    <svg className="footer-wave footer-wave-bottom" viewBox="0 0 1440 150" preserveAspectRatio="none" aria-hidden="true" focusable="false">
      <path d="M0 78C220 40 520 24 820 34S1260 56 1440 40V150H0Z" fill="#132a55" />
      <path d="M0 86C480 74 960 74 1440 86V150H0Z" fill="#7a1d3b" />
      <path d="M0 86C480 74 960 74 1440 86" fill="none" stroke="#d6a648" strokeWidth="2" vectorEffect="non-scaling-stroke" />
      <path d="M0 136C480 118 960 112 1440 116V128C960 124 480 130 0 146Z" fill="#df7a26" />
    </svg>
  );
}

export default function SiteFooter() {
  return (
    <footer className="site-footer">
      <TopWave />
      <div className="footer">
        <span className="footer-star footer-star-a" aria-hidden="true">✦</span>
        <span className="footer-star footer-star-b" aria-hidden="true">✦</span>

        <div className="container footer-grid">
          <Suspense fallback={<FooterMenu links={FALLBACK_LINKS} />}>
            <LiveMenu />
          </Suspense>

          {/* Right half (6 of 12): divider + newsletter box. */}
          <div className="footer-side">
            <div className="footer-divider" aria-hidden="true">
              <span>✦</span>
            </div>

            <div className="newsletter">
              <h4 className="footer-heading">Get Opportunity Alerts</h4>
              <p>Subscribe to receive email updates on new performance opportunities posted by Engagement Partners.</p>
              <NewsletterForm />
              <VisitorCounter />
            </div>
          </div>
        </div>
      </div>

      <BottomWave />
      <div className="footer-pattern" aria-hidden="true" />
    </footer>
  );
}
