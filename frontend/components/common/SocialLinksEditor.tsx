"use client";

// Engagement Partner social media links, added one by one: "Add Social Media",
// pick the platform from a searchable list (with icons), then enter the handle
// or link. A platform already used in another row is not offered again
// ("Other" can be added any number of times). Used by the partner registration
// form and the partner Update Profile page. Rules: lib/social.ts (mirrors the backend).
import { useEffect, useRef, useState, type KeyboardEvent } from "react";
import { SOCIAL_MAX, SOCIAL_PLATFORMS, socialPlatform, type SocialLink, type SocialPlatform } from "@/lib/social";

type Props = {
  rows: SocialLink[];
  onChange: (rows: SocialLink[]) => void;
  /** Messages keyed `social_links.{i}` (client) or `social_links.{i}.value` (API). */
  errors?: Record<string, string | undefined>;
};

/** Platforms that may be repeated in several rows. */
const REPEATABLE = new Set(["other"]);

export default function SocialLinksEditor({ rows, onChange, errors = {} }: Props) {
  const update = (i: number, patch: Partial<SocialLink>) => onChange(rows.map((r, j) => (j === i ? { ...r, ...patch } : r)));
  const error = (i: number) => errors[`social_links.${i}`] ?? errors[`social_links.${i}.value`] ?? errors[`social_links.${i}.platform`];
  /** Platforms row i may pick: its own plus those not used by another row. */
  const available = (i: number) =>
    SOCIAL_PLATFORMS.filter((p) => REPEATABLE.has(p.key) || p.key === rows[i]?.platform || !rows.some((r, j) => j !== i && r.platform === p.key));
  const canAdd = rows.length < SOCIAL_MAX && available(rows.length).length > 0;

  return (
    <div className="social-links">
      {rows.length === 0 && <p className="social-empty">No social media added yet.</p>}
      {rows.map((r, i) => {
        const p = socialPlatform(r.platform);
        const msg = error(i);
        return (
          <div key={i} className="social-item">
            <div className="social-row">
              <PlatformPicker
                // Until a platform is picked the picker carries the row id, so "focus first error" lands here.
                id={p ? `social_links.${i}.platform` : `social_links.${i}`}
                label={`Social media ${i + 1}: platform`}
                value={p}
                options={available(i)}
                invalid={!!msg && !p}
                onChange={(key) => {
                  update(i, { platform: key });
                  window.setTimeout(() => document.getElementById(`social_links.${i}`)?.focus(), 0);
                }}
              />
              <div className="input-group social-value">
                <span className="input-group-text"><i className={`bi ${p?.icon ?? "bi-share"}`} aria-hidden="true" /></span>
                <input
                  id={p ? `social_links.${i}` : undefined}
                  type="text"
                  className={`form-control${msg ? " is-invalid" : ""}`}
                  aria-label={`Social media ${i + 1}: ${p ? `${p.label} handle or link` : "handle or link"}`}
                  aria-invalid={!!msg}
                  aria-describedby={msg ? `social_links.${i}-error` : undefined}
                  maxLength={255}
                  autoComplete="off"
                  placeholder={p ? p.placeholder : "Select a platform first"}
                  disabled={!p}
                  value={r.value}
                  onChange={(e) => update(i, { value: e.target.value })}
                />
              </div>
              <button type="button" className="btn btn-outline-danger social-remove" aria-label={`Remove social media ${i + 1}`}
                onClick={() => onChange(rows.filter((_, j) => j !== i))}>
                <i className="bi bi-trash" aria-hidden="true" />
              </button>
            </div>
            {msg && <div id={`social_links.${i}-error`} className="text-danger small mt-1" role="alert">{msg}</div>}
          </div>
        );
      })}
      {canAdd && (
        <button type="button" className="border-btn rounded-2 social-add" onClick={() => onChange([...rows, { platform: "", value: "" }])}>
          <i className="bi bi-plus-lg me-1" aria-hidden="true" /> Add Social Media
        </button>
      )}
    </div>
  );
}

/** Searchable platform dropdown showing each platform's icon. */
function PlatformPicker({ id, label, value, options, invalid, onChange }: {
  id: string; label: string; value: SocialPlatform | undefined; options: SocialPlatform[]; invalid: boolean; onChange: (key: string) => void;
}) {
  const [open, setOpen] = useState(false);
  const [query, setQuery] = useState("");
  const [active, setActive] = useState(0);
  const wrap = useRef<HTMLDivElement>(null);
  const button = useRef<HTMLButtonElement>(null);
  const search = useRef<HTMLInputElement>(null);
  const listId = `${id}-list`;

  const q = query.trim().toLowerCase();
  const shown = q ? options.filter((o) => o.label.toLowerCase().includes(q) || o.key.includes(q)) : options;

  useEffect(() => {
    if (!open) return;
    search.current?.focus();
    const close = (e: MouseEvent) => { if (!wrap.current?.contains(e.target as Node)) setOpen(false); };
    document.addEventListener("mousedown", close);
    return () => document.removeEventListener("mousedown", close);
  }, [open]);

  // Keep the highlighted option visible while moving with the arrow keys.
  useEffect(() => {
    if (open) document.getElementById(`${id}-opt-${active}`)?.scrollIntoView({ block: "nearest" });
  }, [active, open, id]);

  const show = () => {
    setQuery("");
    setActive(Math.max(0, options.findIndex((o) => o.key === value?.key)));
    setOpen(true);
  };
  const pick = (o: SocialPlatform) => {
    setOpen(false);
    onChange(o.key);
  };
  const onSearchKey = (e: KeyboardEvent<HTMLInputElement>) => {
    if (e.key === "ArrowDown") { e.preventDefault(); setActive((a) => Math.min(a + 1, shown.length - 1)); }
    else if (e.key === "ArrowUp") { e.preventDefault(); setActive((a) => Math.max(a - 1, 0)); }
    else if (e.key === "Enter") { e.preventDefault(); if (shown[active]) pick(shown[active]); }
    else if (e.key === "Escape" || e.key === "Tab") { if (e.key === "Escape") e.preventDefault(); setOpen(false); button.current?.focus(); }
  };

  return (
    <div className="social-platform" ref={wrap}>
      <button
        ref={button}
        id={id}
        type="button"
        className={`form-select social-picker${invalid ? " is-invalid" : ""}`}
        aria-label={value ? `${label}: ${value.label}` : label}
        aria-haspopup="listbox"
        aria-expanded={open}
        onClick={() => (open ? setOpen(false) : show())}
        onKeyDown={(e) => { if ((e.key === "ArrowDown" || e.key === "Enter" || e.key === " ") && !open) { e.preventDefault(); show(); } }}
      >
        {value
          ? <><i className={`bi ${value.icon} social-opt-icon`} aria-hidden="true" /><span>{value.label}</span></>
          : <span className="social-picker-placeholder">Select platform</span>}
      </button>
      {open && (
        <div className="social-menu">
          <div className="social-search">
            <i className="bi bi-search" aria-hidden="true" />
            <input
              ref={search}
              type="text"
              className="form-control form-control-sm"
              placeholder="Search platform"
              aria-label="Search platform"
              role="combobox"
              aria-expanded="true"
              aria-controls={listId}
              aria-activedescendant={shown[active] ? `${id}-opt-${active}` : undefined}
              value={query}
              onChange={(e) => { setQuery(e.target.value); setActive(0); }}
              onKeyDown={onSearchKey}
            />
          </div>
          <ul id={listId} role="listbox" aria-label="Platforms" className="social-options">
            {shown.length === 0 && <li className="social-none">No platform found</li>}
            {shown.map((o, k) => (
              <li
                key={o.key}
                id={`${id}-opt-${k}`}
                role="option"
                aria-selected={o.key === value?.key}
                className={`social-option${k === active ? " active" : ""}${o.key === value?.key ? " selected" : ""}`}
                onMouseEnter={() => setActive(k)}
                onMouseDown={(e) => e.preventDefault()}
                onClick={() => pick(o)}
              >
                <i className={`bi ${o.icon} social-opt-icon`} aria-hidden="true" />
                <span>{o.label}</span>
                {o.key === value?.key && <i className="bi bi-check2 ms-auto" aria-hidden="true" />}
              </li>
            ))}
          </ul>
        </div>
      )}
    </div>
  );
}
