"use client";

// Social media links: click a platform to add its card, then enter the handle or
// link. A platform that is already added is not offered again ("Other" can be
// added any number of times). Used by the partner registration form and by the
// partner and artist Update Profile pages. Rules: lib/social.ts (mirrors the backend).
import type { CSSProperties } from "react";
import { SOCIAL_MAX, SOCIAL_PLATFORMS, socialError, socialPlatform, socialUrl, type SocialLink } from "@/lib/social";
import css from "./SocialLinksEditor.module.css";

type Props = {
  rows: SocialLink[];
  onChange: (rows: SocialLink[]) => void;
  /** Messages keyed `social_links.{i}` (client) or `social_links.{i}.value` (API). */
  errors?: Record<string, string | undefined>;
};

const brand = (color: string) => ({ "--brand": color }) as CSSProperties;

export default function SocialLinksEditor({ rows, onChange, errors = {} }: Props) {
  const error = (i: number) => errors[`social_links.${i}`] ?? errors[`social_links.${i}.value`] ?? errors[`social_links.${i}.platform`];
  const available = rows.length >= SOCIAL_MAX ? [] : SOCIAL_PLATFORMS.filter((p) => p.key === "other" || !rows.some((r) => r.platform === p.key));

  function add(platform: string) {
    const i = rows.length;
    onChange([...rows, { platform, value: "" }]);
    window.setTimeout(() => document.getElementById(`social_links.${i}`)?.focus(), 0);
  }

  return (
    <div className={css.root}>
      {rows.length > 0 && (
        <ul className={css.cards}>
          {rows.map((r, i) => {
            const p = socialPlatform(r.platform) ?? SOCIAL_PLATFORMS[SOCIAL_PLATFORMS.length - 1];
            const msg = error(i);
            const url = socialError(r.platform, r.value) ? null : socialUrl(r);
            return (
              <li key={i} className={css.card} style={brand(p.color)}>
                <div className={css.head}>
                  <span className={css.icon} aria-hidden="true"><i className={`bi ${p.icon}`} /></span>
                  <label htmlFor={`social_links.${i}`} className={css.name}>{p.label}</label>
                  {url && (
                    <a href={url} target="_blank" rel="noopener noreferrer" className={css.open}>
                      <span className={css.openText} aria-hidden="true">Open </span><i className="bi bi-box-arrow-up-right" aria-hidden="true" /><span className="visually-hidden">Open {p.label} page in a new tab</span>
                    </a>
                  )}
                  <button type="button" className={css.remove} aria-label={`Remove ${p.label}`} title="Remove" onClick={() => onChange(rows.filter((_, j) => j !== i))}>
                    <i className="bi bi-trash" aria-hidden="true" />
                  </button>
                </div>
                <input
                  id={`social_links.${i}`}
                  type="text"
                  className={`form-control ${css.input}${msg ? " is-invalid" : ""}`}
                  aria-invalid={!!msg}
                  aria-describedby={msg ? `social_links.${i}-error` : undefined}
                  maxLength={255}
                  autoComplete="off"
                  placeholder={p.placeholder}
                  value={r.value}
                  onChange={(e) => onChange(rows.map((x, j) => (j === i ? { ...x, value: e.target.value } : x)))}
                />
                {msg && <div id={`social_links.${i}-error`} className="text-danger small mt-1" role="alert">{msg}</div>}
              </li>
            );
          })}
        </ul>
      )}
      {available.length > 0 && (
        <div className={css.add} role="group" aria-label="Add social media">
          <p>{rows.length ? "Add another platform" : "Choose a platform to add"}</p>
          <div className={css.chips}>
            {available.map((p) => (
              <button key={p.key} type="button" className={css.chip} style={brand(p.color)} aria-label={`Add ${p.label}`} onClick={() => add(p.key)}>
                <i className={`bi ${p.icon}`} aria-hidden="true" />{p.label}<i className={`bi bi-plus-lg ${css.plus}`} aria-hidden="true" />
              </button>
            ))}
          </div>
        </div>
      )}
    </div>
  );
}
