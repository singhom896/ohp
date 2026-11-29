"use client";

// Terms & Conditions / Privacy Policy / Disclaimer in a popup (registration
// checkbox). The pages are the CMS pages /content/<slug>, loaded from
// GET /public/pages/<slug> and sanitised like the public page (CmsHtml).
// Tabs and "Next" let the visitor read them one by one.
import { useEffect, useRef, useState } from "react";
import { api } from "@/lib/api/client";
import { cmsDocument } from "@/components/site/CmsHtml";

export const POLICIES = [
  { slug: "terms-conditions", label: "Terms & Conditions" },
  { slug: "privacy-policy", label: "Privacy Policy" },
  { slug: "disclaimer", label: "Disclaimer" },
] as const;
export type PolicySlug = (typeof POLICIES)[number]["slug"];

type Page = { title: string; content: string };

export default function PolicyModal({ slug, onChange, onClose }: { slug: PolicySlug | null; onChange: (s: PolicySlug) => void; onClose: () => void }) {
  const [pages, setPages] = useState<Partial<Record<PolicySlug, Page | "error">>>({});
  const closeRef = useRef<HTMLButtonElement>(null);
  const bodyRef = useRef<HTMLDivElement>(null);
  const page = slug ? pages[slug] : undefined;

  // Load each page once.
  useEffect(() => {
    if (!slug || pages[slug]) return;
    let live = true;
    api.get<Page>(`/public/pages/${slug}`)
      .then((r) => live && setPages((c) => ({ ...c, [slug]: { title: r.data.title, content: r.data.content } })))
      .catch(() => live && setPages((c) => ({ ...c, [slug]: "error" })));
    return () => { live = false; };
  }, [slug, pages]);

  // Esc closes; focus the dialog; no page scroll behind it.
  useEffect(() => {
    if (!slug) return;
    const onKey = (e: KeyboardEvent) => e.key === "Escape" && onClose();
    window.addEventListener("keydown", onKey);
    const overflow = document.body.style.overflow;
    document.body.style.overflow = "hidden";
    closeRef.current?.focus();
    return () => { window.removeEventListener("keydown", onKey); document.body.style.overflow = overflow; };
  }, [slug, onClose]);

  // Start each page at the top.
  useEffect(() => { bodyRef.current?.scrollTo({ top: 0 }); }, [slug]);

  if (!slug) return null;
  const index = POLICIES.findIndex((p) => p.slug === slug);
  const next = POLICIES[index + 1];
  const html = page && page !== "error" ? cmsDocument(page.content).html : "";

  return (
    <div className="overlay show policy-overlay" onClick={(e) => e.target === e.currentTarget && onClose()}>
      <div className="policy-modal" role="dialog" aria-modal="true" aria-labelledby="policy-title">
        <div className="policy-head">
          <h2 id="policy-title">{page && page !== "error" ? page.title : POLICIES[index].label}</h2>
          <button ref={closeRef} type="button" className="policy-close" onClick={onClose} aria-label="Close">
            <i className="bi bi-x-lg" aria-hidden="true" />
          </button>
        </div>
        <div className="policy-tabs" role="tablist" aria-label="Policies">
          {POLICIES.map((p, i) => (
            <button key={p.slug} type="button" role="tab" aria-selected={p.slug === slug} className={`policy-tab${p.slug === slug ? " active" : ""}`} onClick={() => onChange(p.slug)}>
              <span className="policy-step">{i + 1}</span>{p.label}
            </button>
          ))}
        </div>
        <div ref={bodyRef} className="policy-body" role="tabpanel" aria-live="polite">
          {!page ? (
            <p className="policy-muted"><span className="spinner-border spinner-border-sm me-2" aria-hidden="true" />Loading…</p>
          ) : page === "error" ? (
            <p className="policy-muted">
              This page could not be loaded. <a href={`/content/${slug}`} target="_blank" rel="noopener noreferrer">Open it in a new tab</a>.
            </p>
          ) : (
            <div className="cms-content" dangerouslySetInnerHTML={{ __html: html }} />
          )}
        </div>
        <div className="policy-foot">
          <a href={`/content/${slug}`} target="_blank" rel="noopener noreferrer" className="policy-link">
            Open in new tab <i className="bi bi-box-arrow-up-right" aria-hidden="true" />
          </a>
          {next ? (
            <button type="button" className="policy-btn" onClick={() => onChange(next.slug)}>Next: {next.label} →</button>
          ) : (
            <button type="button" className="policy-btn" onClick={onClose}>Close</button>
          )}
        </div>
      </div>
    </div>
  );
}
