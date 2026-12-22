"use client";

import Image from "next/image";
import Link from "next/link";
import { usePathname } from "next/navigation";
import { Fragment, useEffect, useRef, useState, type MouseEvent } from "react";
import type { Collapse } from "bootstrap";
import { megaLinkInfo, type NavItem, type NavLink } from "@/lib/data/site-navigation";
import AuthActions from "@/components/site/AuthActions";
import { SITE_NAME, SITE_TAGLINE_LINES } from "@/lib/site";

/**
 * Main site navigation.
 * - Menu items come from the admin console via MainNav.tsx; an item with
 *   children opens a mega menu under the header: the menu's own details on
 *   the left with a "Register as an artist" action, its links (icon +
 *   description) in columns of 2 rows. Hover opens it for a look; a click on
 *   the label keeps it open until a click outside, Escape or another click.
 * - Mobile menu (< 1200px): Bootstrap 5 Collapse via data-bs-toggle on the
 *   toggler; we keep a handle on the instance so the menu can close itself
 *   after a link is chosen or Escape is pressed.
 */
/** Internal links use next/link; external ones (target "_blank" in the admin) open a new tab. */
function MenuLink({ link, className, current }: { link: NavLink; className?: string; current?: boolean }) {
  if (link.external || /^https?:\/\//i.test(link.href)) {
    return (
      <a className={className} href={link.href} target="_blank" rel="noopener noreferrer">
        {link.label}
      </a>
    );
  }
  return (
    <Link className={className} href={link.href} aria-current={current ? "page" : undefined}>
      {link.label}
    </Link>
  );
}

/** One link in the mega menu: small gold icon, title and a one-line description. */
function MegaLink({ link, current }: { link: NavLink; current: boolean }) {
  const info = megaLinkInfo(link);
  const external = link.external || /^https?:\/\//i.test(link.href);
  const inner = (
    <>
      <i className={`bi ${info.icon} mega-ico`} aria-hidden="true" />
      <span className="mega-txt">
        <b>{link.label}{external && <i className="bi bi-box-arrow-up-right mega-ext" aria-label="(opens in a new tab)" />}</b>
        {info.desc && <small>{info.desc}</small>}
      </span>
    </>
  );
  return external ? (
    <a className="mega-link" href={link.href} target="_blank" rel="noopener noreferrer">{inner}</a>
  ) : (
    <Link className={`mega-link${current ? " is-current" : ""}`} href={link.href} aria-current={current ? "page" : undefined}>{inner}</Link>
  );
}

/** Hover opens the menu only on devices with a real mouse (touch uses the click). */
const canHover = () => typeof window !== "undefined" && window.matchMedia("(hover: hover) and (pointer: fine) and (min-width: 1200px)").matches;

export default function Navbar({ items }: { items: NavItem[] }) {
  const pathname = usePathname();
  const [openMenu, setOpenMenu] = useState<string | null>(null);
  // A menu opened by clicking its label stays open (pinned) until a click outside,
  // Escape, a link, or another click on the label; hover then does not close it.
  const [pinned, setPinned] = useState<string | null>(null);
  const navRef = useRef<HTMLElement>(null);
  const collapseRef = useRef<Collapse | null>(null);
  const hoverTimer = useRef<ReturnType<typeof setTimeout> | null>(null);

  const closeMenu = () => { setOpenMenu(null); setPinned(null); };

  // Hover: open after a short pause, close a little after the pointer leaves (so moving
  // diagonally from the label into the panel does not close it). Ignored while pinned.
  const hoverOpen = (id: string) => {
    if (!canHover() || pinned) return;
    if (hoverTimer.current) clearTimeout(hoverTimer.current);
    hoverTimer.current = setTimeout(() => setOpenMenu(id), 90);
  };
  const hoverClose = () => {
    if (!canHover() || pinned) return;
    if (hoverTimer.current) clearTimeout(hoverTimer.current);
    hoverTimer.current = setTimeout(() => setOpenMenu(null), 220);
  };
  const onTriggerClick = (id: string) => {
    if (hoverTimer.current) clearTimeout(hoverTimer.current);
    if (pinned === id) { closeMenu(); return; }
    setOpenMenu(id);
    setPinned(id);
  };
  useEffect(() => () => { if (hoverTimer.current) clearTimeout(hoverTimer.current); }, []);

  useEffect(() => {
    let cancelled = false;
    import("bootstrap").then(({ Collapse }) => {
      if (!cancelled && navRef.current) {
        collapseRef.current = Collapse.getOrCreateInstance(navRef.current, { toggle: false });
      }
    });

    // Click anywhere outside the open mega menu (label or panel) closes it.
    const onDocumentClick = (e: globalThis.MouseEvent) => {
      if (!(e.target as Element | null)?.closest(".nav-dropdown")) { setOpenMenu(null); setPinned(null); }
    };
    const onKeyDown = (e: KeyboardEvent) => {
      if (e.key === "Escape") {
        setOpenMenu(null);
        setPinned(null);
        collapseRef.current?.hide();
      }
    };
    document.addEventListener("click", onDocumentClick);
    document.addEventListener("keydown", onKeyDown);
    return () => {
      cancelled = true;
      document.removeEventListener("click", onDocumentClick);
      document.removeEventListener("keydown", onKeyDown);
    };
  }, []);

  // Choosing any link inside the menu closes the dropdown and the mobile menu.
  const onNavClick = (e: MouseEvent<HTMLElement>) => {
    if ((e.target as Element).closest("a")) {
      closeMenu();
      collapseRef.current?.hide();
    }
  };

  return (
    <header>
      <div className="container nav-row">
        <Link className="brand" href="/">
          <Image className="brand-logo" src="/assets/console/oh-mark.png" alt="" width={112} height={122} priority />
          <span className="brand-copy">
            <strong>{SITE_NAME}</strong>
            <span>{SITE_TAGLINE_LINES.map((line, i) => <Fragment key={i}>{i > 0 && <br />}{line}</Fragment>)}</span>
          </span>
        </Link>

        <nav
          className="main-nav collapse"
          id="mainNav"
          aria-label="Main navigation"
          ref={navRef}
          onClick={onNavClick}
        >
          {items.map((item) =>
            "children" in item ? (
              <div
                key={item.id}
                className={`nav-dropdown${openMenu === item.id ? " open" : ""}${item.children.some((c) => c.href === pathname) ? " has-current" : ""}`}
                onMouseEnter={() => hoverOpen(item.id)}
                onMouseLeave={hoverClose}
              >
                <button
                  type="button"
                  className="nav-item trigger"
                  aria-expanded={openMenu === item.id}
                  aria-controls={`${item.id}-panel`}
                  onClick={() => onTriggerClick(item.id)}
                >
                  {item.label}
                  <i className="bi bi-chevron-down nav-caret" aria-hidden="true" />
                </button>
                <div className="mega-panel" id={`${item.id}-panel`}>
                  {/* Left: the main menu's own details (Administration -> Menus: its icon and description). */}
                  <div className="mega-intro">
                    <span className="mega-kicker">
                      <i className={`bi ${item.icon && /^bi-[a-z0-9-]+$/.test(item.icon) ? item.icon : "bi-grid"}`} aria-hidden="true" /> Explore
                    </span>
                    <h2>{item.label}</h2>
                    {item.desc && <p>{item.desc}</p>}
                    <Link href="/register" className="mega-action">
                      Register as an artist <i className="bi bi-arrow-right" aria-hidden="true" />
                    </Link>
                  </div>
                  {/* Right: the links in columns of 2 rows (at most 3 columns; more links add rows). */}
                  <div className="mega-cols" style={{ ["--mega-cols" as string]: Math.min(3, Math.ceil(item.children.length / 2)) }}>
                    <span className="mega-kicker mega-cols-head">In {item.label}</span>
                    {item.children.map((child) => (
                      <MegaLink key={child.label} link={child} current={pathname === child.href} />
                    ))}
                  </div>
                </div>
              </div>
            ) : (
              <MenuLink
                key={item.label}
                link={item}
                className={`nav-item${pathname === item.href ? " active" : ""}`}
                current={pathname === item.href}
              />
            )
          )}

          <div className="nav-mobile-actions">
            <AuthActions />
          </div>
        </nav>

        <div className="nav-actions">
          <AuthActions />
        </div>

        <button
          className="nav-toggler"
          type="button"
          data-bs-toggle="collapse"
          data-bs-target="#mainNav"
          aria-controls="mainNav"
          aria-expanded="false"
          aria-label="Toggle navigation"
        >
          <span className="nav-toggler-bar" />
          <span className="nav-toggler-bar" />
          <span className="nav-toggler-bar" />
        </button>
      </div>
    </header>
  );
}
