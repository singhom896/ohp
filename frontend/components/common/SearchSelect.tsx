"use client";

// Single select with a search box; options are listed A-Z. A visually hidden native
// <select> carries name / value / required, so GET filter forms submit it and
// lib/form-check validates it like any other select.
import { Fragment, useEffect, useId, useMemo, useRef, useState } from "react";
import s from "./SearchSelect.module.css";

/** icon: optional Bootstrap Icons class (e.g. "bi-images") shown before the label; also searchable.
 *  group: optional heading the option is listed under; also searchable. Grouped lists keep the order given
 *  (options of a group must be together) instead of A-Z. */
export type SearchOption = { value: string | number; label: string; icon?: string; group?: string };

type Props = {
  name: string;
  /** Id of the hidden select (what a <label htmlFor> points to); defaults to name. */
  id?: string;
  options: SearchOption[];
  /** Kept after the A-Z list, unsorted (e.g. "Other (please specify)"). */
  trailing?: SearchOption[];
  /** Controlled value; leave out (with defaultValue) inside plain GET forms. */
  value?: string | number | null;
  defaultValue?: string;
  onChange?: (value: string) => void;
  /** Label of the empty choice ("All", "Select art form"); none when undefined. */
  placeholder?: string;
  disabled?: boolean;
  required?: boolean;
  invalid?: boolean;
  /** Classes of the visible box, e.g. "form-select" inside the console. */
  className?: string;
  ariaLabel?: string;
  /** Key of its error when that is not the name (lib/form-check.ts). */
  errorKey?: string;
};

const byLabel = (a: SearchOption, b: SearchOption) => a.label.localeCompare(b.label, "en", { sensitivity: "base", numeric: true });

export default function SearchSelect({ name, id, options, trailing = [], value, defaultValue = "", onChange, placeholder, disabled, required, invalid, className = "", ariaLabel, errorKey }: Props) {
  const [own, setOwn] = useState(defaultValue);
  const current = value === undefined ? own : value == null ? "" : String(value);
  const [open, setOpen] = useState(false);
  const [query, setQuery] = useState("");
  const [active, setActive] = useState(0);
  const rootRef = useRef<HTMLDivElement>(null);
  const toggleRef = useRef<HTMLButtonElement>(null);
  const listId = useId();

  const all = useMemo(() => [...(options.some((o) => o.group) ? options : [...options].sort(byLabel)), ...trailing], [options, trailing]);
  const shown = useMemo(() => {
    const q = query.trim().toLowerCase();
    const hits = q ? all.filter((o) => o.label.toLowerCase().includes(q) || (o.icon ?? "").toLowerCase().includes(q) || (o.group ?? "").toLowerCase().includes(q)) : all;
    return placeholder !== undefined && !q ? [{ value: "", label: placeholder }, ...hits] : hits;
  }, [all, query, placeholder]);
  const selected = all.find((o) => String(o.value) === current);

  useEffect(() => {
    if (!open) return;
    const outside = (e: PointerEvent) => { if (!rootRef.current?.contains(e.target as Node)) setOpen(false); };
    document.addEventListener("pointerdown", outside);
    return () => document.removeEventListener("pointerdown", outside);
  }, [open]);

  useEffect(() => {
    if (open) rootRef.current?.querySelector<HTMLElement>(`[data-index="${active}"]`)?.scrollIntoView({ block: "nearest" });
  }, [active, open]);

  const choose = (v: string) => {
    if (value === undefined) setOwn(v);
    onChange?.(v);
    setOpen(false);
    toggleRef.current?.focus();
  };
  const openList = () => {
    if (disabled) return;
    setQuery("");
    setActive(Math.max(0, shown.findIndex((o) => String(o.value) === current)));
    setOpen(true);
  };

  function onKey(e: React.KeyboardEvent) {
    if (e.key === "Escape" && open) { e.stopPropagation(); setOpen(false); toggleRef.current?.focus(); return; }
    if (!open) {
      if (["ArrowDown", "ArrowUp", "Enter", " "].includes(e.key)) { e.preventDefault(); openList(); }
      return;
    }
    if (e.key === "ArrowDown") { e.preventDefault(); setActive((i) => Math.min(shown.length - 1, i + 1)); }
    else if (e.key === "ArrowUp") { e.preventDefault(); setActive((i) => Math.max(0, i - 1)); }
    else if (e.key === "Enter") { e.preventDefault(); const o = shown[active]; if (o) choose(String(o.value)); }
    else if (e.key === "Tab") setOpen(false);
  }

  return (
    <div ref={rootRef} className={`${s.root} ss-root`} onKeyDown={onKey}>
      <select
        className={s.native}
        id={id ?? name}
        name={name}
        data-error-key={errorKey}
        value={current}
        onChange={(e) => choose(e.target.value)}
        onFocus={() => toggleRef.current?.focus()}
        disabled={disabled}
        required={required}
        aria-invalid={invalid || undefined}
        tabIndex={-1}
        aria-hidden="true"
      >
        <option value="" />
        {all.map((o) => <option key={String(o.value)} value={String(o.value)}>{o.label}</option>)}
      </select>
      <button
        ref={toggleRef}
        type="button"
        className={`${className ? `${s.bare} ${className}` : s.toggle}${invalid ? " is-invalid" : ""}`}
        disabled={disabled}
        aria-haspopup="listbox"
        aria-expanded={open}
        aria-controls={listId}
        aria-label={`${ariaLabel ?? name}: ${selected?.label ?? placeholder ?? "Select"}`}
        onClick={() => (open ? setOpen(false) : openList())}
      >
        {selected?.icon && <i className={`bi ${selected.icon} ${s.icon}`} aria-hidden="true" />}
        <span className={selected ? s.value : s.placeholder}>{selected?.label ?? placeholder ?? "Select"}</span>
      </button>
      {open && (
        <div className={s.menu}>
          <div className={s.search}>
            <i className="bi bi-search" aria-hidden="true" />
            <input
              type="search"
              autoFocus
              placeholder="Type to search…"
              aria-label={`Search ${ariaLabel ?? name}`}
              aria-controls={listId}
              aria-activedescendant={shown[active] ? `${listId}-${active}` : undefined}
              value={query}
              onChange={(e) => { setQuery(e.target.value); setActive(0); }}
            />
          </div>
          <ul className={s.list} id={listId} role="listbox" aria-label={ariaLabel ?? name}>
            {shown.length ? shown.map((o, i) => (
              <Fragment key={String(o.value) || "__empty"}>
                {o.group && o.group !== shown[i - 1]?.group && <li className={s.group} role="presentation">{o.group}</li>}
                <li
                  id={`${listId}-${i}`}
                  data-index={i}
                  role="option"
                  aria-selected={String(o.value) === current}
                  className={`${s.option}${i === active ? ` ${s.active}` : ""}${String(o.value) === current ? ` ${s.selected}` : ""}${o.value === "" ? ` ${s.empty}` : ""}`}
                  onPointerEnter={() => setActive(i)}
                  onClick={() => choose(String(o.value))}
                >
                  {o.icon && <i className={`bi ${o.icon} ${s.icon}`} aria-hidden="true" />}
                  {o.label}
                </li>
              </Fragment>
            )) : <li className={s.none}>No match found</li>}
          </ul>
        </div>
      )}
    </div>
  );
}
