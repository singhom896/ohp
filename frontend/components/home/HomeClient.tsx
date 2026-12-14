"use client";

// Small interactive pieces of the home page (the sections themselves are
// server components in HomeSections.tsx).
import { useEffect, useRef, useState } from "react";
import type { Testimonial } from "@/lib/data/home";

const reducedMotion = () => typeof window !== "undefined" && window.matchMedia("(prefers-reduced-motion: reduce)").matches;

/**
 * Pause / play button for the announcements ticker (GIGW / WCAG 2.2.2: moving text needs a
 * way to stop it). Sets data-paused on the surrounding .an-strip; the CSS stops the animation.
 */
export function TickerPause() {
  const ref = useRef<HTMLButtonElement>(null);
  const [paused, setPaused] = useState(false);
  useEffect(() => {
    const strip = ref.current?.closest(".an-strip");
    if (strip) strip.toggleAttribute("data-paused", paused);
  }, [paused]);
  return (
    <button ref={ref} type="button" className="an-pause" onClick={() => setPaused((p) => !p)}
      aria-pressed={paused} aria-label={paused ? "Play announcements" : "Pause announcements"}
      title={paused ? "Play" : "Pause"}>
      <i className={`bi ${paused ? "bi-play-fill" : "bi-pause-fill"}`} aria-hidden="true" />
    </button>
  );
}

/**
 * Horizontal row of art-form cards moved with previous / next arrows (no auto-scroll).
 * Also swipeable on touch and scrollable with the keyboard; an arrow is disabled at its end,
 * and both are hidden when every card already fits.
 */
export function CategoryScroller({ children }: { children: React.ReactNode }) {
  const ref = useRef<HTMLDivElement>(null);
  // Start with the arrows shown (there are usually more cards than fit) so the row does not jump on load.
  const [edge, setEdge] = useState({ start: true, end: false });

  useEffect(() => {
    const el = ref.current;
    if (!el) return;
    const update = () => setEdge({
      start: el.scrollLeft <= 2,
      end: el.scrollLeft + el.clientWidth >= el.scrollWidth - 2,
    });
    update();
    el.addEventListener("scroll", update, { passive: true });
    const ro = new ResizeObserver(update);
    ro.observe(el);
    return () => { el.removeEventListener("scroll", update); ro.disconnect(); };
  }, []);

  const move = (dir: 1 | -1) => {
    const el = ref.current;
    if (!el) return;
    const card = el.firstElementChild as HTMLElement | null;
    const step = card ? card.offsetWidth + 14 : 200; // 14 = gap between cards
    // Move by the cards that fit in view, at least one.
    const by = Math.max(1, Math.floor(el.clientWidth / step)) * step;
    el.scrollBy({ left: dir * by, behavior: reducedMotion() ? "auto" : "smooth" });
  };

  const fits = edge.start && edge.end;
  return (
    <div className={`cat-scroller${fits ? " fits" : ""}`}>
      <div className="cat-row" ref={ref} tabIndex={0} aria-label="Art forms">{children}</div>
      {/* Previous / next buttons centred below the row. */}
      <div className="cat-nav" hidden={fits}>
        <button type="button" className="cat-arrow prev" onClick={() => move(-1)} disabled={edge.start}
          aria-label="Previous art forms">
          <i className="bi bi-chevron-left" aria-hidden="true" />
        </button>
        <button type="button" className="cat-arrow next" onClick={() => move(1)} disabled={edge.end}
          aria-label="Next art forms">
          <i className="bi bi-chevron-right" aria-hidden="true" />
        </button>
      </div>
    </div>
  );
}

/** Number that counts up from 0 the first time it scrolls into view. The server renders the final value. */
export function CountUp({ value, suffix = "" }: { value: number; suffix?: string }) {
  const ref = useRef<HTMLSpanElement>(null);
  const [shown, setShown] = useState(value);

  useEffect(() => {
    const el = ref.current;
    if (!el || value <= 0 || reducedMotion()) return;
    let frame = 0;
    const io = new IntersectionObserver(
      ([entry]) => {
        if (!entry.isIntersecting) return;
        io.disconnect();
        const start = performance.now();
        const duration = 1200;
        const tick = (now: number) => {
          const p = Math.min(1, (now - start) / duration);
          setShown(Math.round(value * (1 - Math.pow(1 - p, 3)))); // ease-out
          if (p < 1) frame = requestAnimationFrame(tick);
        };
        setShown(0);
        frame = requestAnimationFrame(tick);
      },
      { threshold: 0.4 },
    );
    io.observe(el);
    return () => {
      io.disconnect();
      cancelAnimationFrame(frame);
    };
  }, [value]);

  return (
    <span ref={ref}>
      {shown.toLocaleString("en-IN")}
      {suffix}
    </span>
  );
}

/** One testimonial section with "Artists" / "Engagement Partners" tabs. */
export function TestimonialTabs({ groups }: { groups: { key: string; label: string; icon: string; intro: string; items: Testimonial[] }[] }) {
  const [active, setActive] = useState(groups[0]?.key);
  const group = groups.find((g) => g.key === active) ?? groups[0];

  return (
    <>
      <div className="t-tabs" role="tablist" aria-label="Testimonials">
        {groups.map((g) => (
          <button
            key={g.key}
            type="button"
            role="tab"
            id={`t-tab-${g.key}`}
            aria-selected={g.key === group.key}
            aria-controls={`t-panel-${g.key}`}
            className={`t-tab${g.key === group.key ? " active" : ""}`}
            onClick={() => setActive(g.key)}
          >
            <i className={`bi ${g.icon}`} aria-hidden="true" /> {g.label}
          </button>
        ))}
      </div>
      <p className="t-intro">{group.intro}</p>
      <div className="testimonial-grid" role="tabpanel" id={`t-panel-${group.key}`} aria-labelledby={`t-tab-${group.key}`} key={group.key}>
        {group.items.map((t) => (
          <article key={t.name} className="testimonial-card t-fade">
            <div className="t-card-top">
              <div className="quote" aria-hidden="true">“</div>
              <div className="t-stars" aria-label="Rated 5 out of 5">
                {[1, 2, 3, 4, 5].map((n) => <i key={n} className="bi bi-star-fill" aria-hidden="true" />)}
              </div>
            </div>
            <p className="testimonial-text">{t.quote}</p>
            <div className="person">
              <div className={`avatar ${t.tone}`}>{t.initials}</div>
              <div>
                <strong>{t.name}</strong>
                <span>{t.role}</span>
              </div>
            </div>
          </article>
        ))}
      </div>
    </>
  );
}

/**
 * Fades sections in as they scroll into view. Only elements with [data-reveal]
 * are affected; content is fully visible without JavaScript or with reduced motion.
 *
 * Uses the Web Animations API instead of adding a class: sections streamed in later
 * (Suspense) are picked up before React hydrates them, and changing their
 * className then caused a hydration mismatch. An animation never touches attributes.
 */
export function ScrollReveal() {
  useEffect(() => {
    if (reducedMotion() || !("IntersectionObserver" in window) || typeof Element.prototype.animate !== "function") return;
    const seen = new WeakSet<Element>();
    const fades = new Map<Element, Animation>();
    const io = new IntersectionObserver(
      (entries) => {
        for (const e of entries) {
          if (!e.isIntersecting) continue;
          io.unobserve(e.target);
          fades.get(e.target)?.play();
        }
      },
      { rootMargin: "0px 0px -8% 0px", threshold: 0.08 },
    );
    const track = () => {
      for (const el of Array.from(document.querySelectorAll<HTMLElement>("[data-reveal]"))) {
        if (seen.has(el)) continue;
        seen.add(el);
        // Already on screen: leave as is (no flash for the first view).
        if (el.getBoundingClientRect().top < window.innerHeight) continue;
        // Hidden (paused at the first frame) until it scrolls into view.
        const a = el.animate(
          [{ opacity: 0, transform: "translateY(22px)" }, { opacity: 1, transform: "none" }],
          { duration: 700, easing: "ease", fill: "both" },
        );
        a.pause();
        a.onfinish = () => { a.cancel(); fades.delete(el); }; // back to the element's own styles
        fades.set(el, a);
        io.observe(el);
      }
    };
    track();
    // Sections streamed in later (Suspense) are picked up too.
    const mo = new MutationObserver(track);
    mo.observe(document.body, { childList: true, subtree: true });
    return () => {
      io.disconnect();
      mo.disconnect();
      fades.forEach((a) => a.cancel());
      fades.clear();
    };
  }, []);
  return null;
}
