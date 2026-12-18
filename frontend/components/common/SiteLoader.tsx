"use client";

// Full-page loader of the public website and the pages after login: the logo
// inside a turning ring.
// Shown (1) while the site opens for the first time and (2) when a link to another
// page takes longer than SHOW_AFTER_MS. After login it also waits for the page's
// data. Data loaded later (a tab, a search) shows the smaller <Loader /> in its place;
// lists of the website use .op-loading. Styles: styles/loader.css.
import { Suspense, useCallback, useEffect, useRef, type RefObject } from "react";
import Image from "next/image";
import { usePathname, useSearchParams } from "next/navigation";
import { SITE_NAME } from "@/lib/site";

/** Faster page changes show no loader, so the screen does not flicker. */
const SHOW_AFTER_MS = 200;
/** Never keep the page covered longer than this (e.g. the page change was cancelled). */
const GIVE_UP_MS = 10_000;

/** Loaders inside a page after login. While one of them is there, the full-page loader
 *  stays and covers it, so only one loader is ever seen. */
const INNER = ".console-loader, .side-navigation .spinner-border";

/** boot: from the server, before the scripts run · wait: first load, data not here yet ·
 *  soon: page change just started, nothing shown yet · busy: page change takes long · done: hidden */
type State = "boot" | "wait" | "soon" | "busy" | "done";
type Box = RefObject<HTMLDivElement | null>;

// The state is set on the element itself: React never re-renders the page for it.
const setState = (box: Box, state: State) => {
  if (box.current) box.current.dataset.state = state;
};
/** Hidden pages (kept by Next.js for the Back button) do not count. */
const stillLoading = () => [...document.querySelectorAll(INNER)].some((el) => el.getClientRects().length > 0);

/** The logo in a turning ring; its size comes from the box around it. */
export function LoaderRing() {
  return (
    <span className="loader-ring">
      <Image src="/assets/console/oh-mark.png" alt="" width={56} height={61} loading="eager" />
    </span>
  );
}

export default function SiteLoader() {
  const box = useRef<HTMLDivElement>(null);

  return (
    <>
      <div ref={box} className="site-loader" data-state="boot" role="status">
        <LoaderRing />
        <span>Loading {SITE_NAME}…</span>
      </div>
      <noscript><style>{".site-loader{display:none}"}</style></noscript>
      <Suspense fallback={null}>
        <LoaderEvents box={box} />
      </Suspense>
    </>
  );
}

function LoaderEvents({ box }: { box: Box }) {
  const pathname = usePathname();
  const url = `${pathname}?${useSearchParams()}`;
  const timers = useRef<number[]>([]);
  const shownPath = useRef<string | null>(null);

  const finish = useCallback(() => {
    timers.current.forEach(clearTimeout);
    timers.current = [];
    setState(box, "done");
  }, [box]);

  const start = useCallback(() => {
    finish();
    setState(box, "soon");
    timers.current = [window.setTimeout(() => setState(box, "busy"), SHOW_AFTER_MS), window.setTimeout(finish, GIVE_UP_MS)];
  }, [box, finish]);

  // The new page is here: hide the loader once its data has arrived too.
  useEffect(() => {
    if (shownPath.current === null) {
      setState(box, "wait");
      timers.current = [window.setTimeout(finish, GIVE_UP_MS)];
    } else if (shownPath.current !== pathname && box.current?.dataset.state === "done" && stillLoading()) {
      start(); // page changed by code, not by a link
    }
    shownPath.current = pathname;

    let quiet = 0; // two checks in a row: one loader may be followed by the next
    const check = window.setInterval(() => {
      quiet = stillLoading() ? 0 : quiet + 1;
      if (quiet < 2 && box.current?.dataset.state !== "done") return;
      window.clearInterval(check);
      finish();
    }, 50);
    return () => window.clearInterval(check);
  }, [url, pathname, box, start, finish]);

  useEffect(() => {
    const onClick = (e: MouseEvent) => {
      if (e.button !== 0 || e.metaKey || e.ctrlKey || e.shiftKey || e.altKey) return;
      const a = e.target instanceof Element ? e.target.closest("a") : null;
      if (!a?.href || (a.target && a.target !== "_self") || a.hasAttribute("download")) return;
      const to = new URL(a.href, location.href);
      // Other sites, mailto:/tel: and #sections of this page do not change the page.
      if (to.origin !== location.origin || (to.pathname === location.pathname && to.search === location.search)) return;
      start();
    };
    // Back button to a page kept by the browser.
    const onShow = (e: PageTransitionEvent) => { if (e.persisted) finish(); };
    // Capture: next/link cancels the click before it reaches the document.
    document.addEventListener("click", onClick, true);
    window.addEventListener("pageshow", onShow);
    return () => {
      document.removeEventListener("click", onClick, true);
      window.removeEventListener("pageshow", onShow);
    };
  }, [start, finish]);

  return null;
}
