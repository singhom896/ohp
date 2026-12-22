// /site-map - every page of the public website, grouped. Built from Administration ->
// Menus (Main Menu and Footer Menu), so a menu added, renamed or switched off there
// changes here too. Linked from the footer (components/site/SiteFooter.tsx).
import type { Metadata } from "next";
import Link from "next/link";
import { Suspense } from "react";
import PageHero from "@/components/site/pages/PageHero";
import { getFooterMenu, getMainMenu, type MenuEntry } from "@/lib/api/public";
import { mainNav, resolveMenuHref } from "@/lib/data/site-navigation";
import { SITE_NAME } from "@/lib/site";

export const metadata: Metadata = { title: "Site Map" };

type MapLink = { label: string; href: string; external: boolean };
type MapGroup = { title: string; icon: string; links: MapLink[] };

/** Pages that are not in a menu: the buttons of the header. */
const ACCOUNT: MapLink[] = [
  { label: "Discover Opportunities", href: "/opportunities", external: false },
  { label: "Register", href: "/register", external: false },
  { label: "Login", href: "/login", external: false },
  { label: "Forgot Password", href: "/forgot-password", external: false },
  // Linked from here only (DPDP right to erasure without signing in).
  { label: "Delete Account", href: "/delete-account", external: false },
];

export default function SiteMapPage() {
  return (
    <main id="main-content" className="op-page">
      <PageHero title="Site Map" intro={`All pages of the ${SITE_NAME} website in one place.`} />
      <div className="container">
        <Suspense fallback={<div className="op-loading">Loading site map…</div>}>
          <SiteMap />
        </Suspense>
      </div>
    </main>
  );
}

function toGroups(main: MenuEntry[], footer: MenuEntry[]): MapGroup[] {
  // Each page once, in the first group that has it. This page itself is left out.
  const seen = new Set(["/site-map"]);
  const pick = (links: MapLink[]) => links.filter((l) => !seen.has(l.href) && seen.add(l.href));
  const links = (items: { title: string; url: string; target: string }[]) =>
    items.flatMap((m): MapLink[] => {
      const href = resolveMenuHref(m.url);
      return href ? [{ label: m.title, href, external: m.target === "_blank" || /^https?:\/\//i.test(href) }] : [];
    });

  const pages = main.length
    ? links(main.filter((m) => !m.children.length))
    : mainNav.flatMap((n) => ("href" in n ? [{ label: n.label, href: n.href, external: false }] : []));
  const groups: MapGroup[] = [
    { title: "Main Pages", icon: "bi-house-door", links: pick(pages) },
    ...main.filter((m) => m.children.length).map((m) => ({
      title: m.title,
      icon: m.icon && /^bi-[a-z0-9-]+$/.test(m.icon) ? m.icon : "bi-folder2-open",
      links: pick(links([m, ...m.children])),
    })),
    { title: "Opportunities & Account", icon: "bi-person-circle", links: pick(ACCOUNT) },
    { title: "Policies & Other Links", icon: "bi-shield-check", links: pick(links(footer.flatMap((m) => [m, ...m.children]))) },
  ];
  return groups.filter((g) => g.links.length);
}

async function SiteMap() {
  const [main, footer] = await Promise.all([getMainMenu(), getFooterMenu()]);
  return (
    <nav className="sm-grid" aria-label="Site map">
      {toGroups(main, footer).map((g) => (
        <section key={g.title} className="sm-card">
          <h2><i className={`bi ${g.icon}`} aria-hidden="true" />{g.title}</h2>
          <ul>
            {g.links.map((l) => (
              <li key={l.href}>
                {l.external ? (
                  <a href={l.href} target="_blank" rel="noopener noreferrer">{l.label} <i className="bi bi-box-arrow-up-right" aria-hidden="true" /><span className="visually-hidden"> (opens in a new tab)</span></a>
                ) : (
                  <Link href={l.href}>{l.label}</Link>
                )}
              </li>
            ))}
          </ul>
        </section>
      ))}
    </nav>
  );
}
