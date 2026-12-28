"use client";

import { useEffect, useRef, useState } from "react";
import SearchSelect from "@/components/common/SearchSelect";

// React versions of the Blade components in backend/resources/views/components:
// <x-text-input>, <x-select-input>, <x-textarea>, plus a file input with the
// same look. Markup and classes are kept identical so style.css applies.

type Base = {
  name: string;
  label: string;
  required?: boolean;
  error?: string;
  help?: React.ReactNode;
};

function Label({ name, label, required }: Pick<Base, "name" | "label" | "required">) {
  return (
    <label htmlFor={name} className="form-label fw-bold mb-2">
      {label}{" "}
      {required && (
        <sup className="text-danger" aria-hidden="true">
          *
        </sup>
      )}
    </label>
  );
}

function Feedback({ error, help }: Pick<Base, "error" | "help">) {
  return (
    <>
      {help && <small className="text-muted d-block">{help}</small>}
      {error && <small className="text-danger d-block">{error}</small>}
    </>
  );
}

type TextInputProps = Base &
  Omit<React.InputHTMLAttributes<HTMLInputElement>, "name" | "value" | "onChange"> & {
    icon?: string;
    value: string | number | null | undefined;
    onChange: (value: string) => void;
  };

export function TextInput({ name, label, required, error, help, icon, value, onChange, type = "text", className, ...rest }: TextInputProps) {
  return (
    <>
      <Label name={name} label={label} required={required} />
      <div className="input-group rounded-1">
        {icon && (
          <span className="input-group-text text-blue bg-white" id={`${name}-icon`}>
            <i className={`bi ${icon}`} />
          </span>
        )}
        <input
          type={type}
          name={name}
          id={name}
          className={`form-control${error ? " is-invalid" : ""}${className ? ` ${className}` : ""}`}
          aria-label={label}
          aria-invalid={!!error || undefined}
          value={value ?? ""}
          onChange={(e) => onChange(e.target.value)}
          required={required}
          {...rest}
        />
      </div>
      <Feedback error={error} help={help} />
    </>
  );
}

/** icon: optional Bootstrap Icons class shown beside the label (searchable selects only). */
/** `group`: heading the option is listed under (single selects; options of a group must be together). */
export type Option = { value: string | number; label: string; icon?: string; group?: string };

/** Accepts [{value,label}], {value: label} maps (Laravel pluck()) or [{id,name}] rows. */
export function toOptions(src: unknown, labelKey = "name", valueKey = "id"): Option[] {
  if (!src) return [];
  if (Array.isArray(src)) {
    return src.map((r) =>
      r && typeof r === "object"
        ? "value" in r && "label" in r
          ? (r as Option)
          : { value: (r as Record<string, string | number>)[valueKey], label: String((r as Record<string, unknown>)[labelKey] ?? "") }
        : { value: r as string, label: String(r) }
    );
  }
  if (typeof src === "object") return Object.entries(src as Record<string, string>).map(([value, label]) => ({ value, label }));
  return [];
}

type SelectProps = Base & {
  icon?: string;
  value: string | number | null | undefined;
  onChange: (value: string) => void;
  options: Option[];
  placeholder?: string;
  disabled?: boolean;
  /** Search box + A-Z list, or the given order when options have groups (SearchSelect). */
  searchable?: boolean;
  /** Searchable only: options kept after the A-Z list. */
  trailing?: Option[];
  /** Key of its error when that is not the name (lib/form-check.ts). */
  errorKey?: string;
};

export function SelectInput({ name, label, required, error, help, icon, value, onChange, options, placeholder, disabled, searchable, trailing, errorKey }: SelectProps) {
  return (
    <>
      <Label name={name} label={label} required={required} />
      <div className="input-group rounded-1">
        {icon && (
          <span className="input-group-text text-blue bg-white">
            <i className={`bi ${icon}`} />
          </span>
        )}
        {searchable ? (
          <SearchSelect name={name} value={value} onChange={onChange} options={options} trailing={trailing} placeholder={placeholder}
            disabled={disabled} required={required} invalid={!!error} className="form-select" ariaLabel={label} errorKey={errorKey} />
        ) : (
        <select
          className={`form-select${error ? " is-invalid" : ""}`}
          id={name}
          name={name}
          data-error-key={errorKey}
          aria-label={label}
          value={value == null ? "" : String(value)}
          onChange={(e) => onChange(e.target.value)}
          disabled={disabled}
          required={required}
        >
          {placeholder !== undefined && <option value="">{placeholder}</option>}
          {optionGroups(options).map(([group, items]) => {
            const list = items.map((o) => <option key={String(o.value)} value={String(o.value)}>{o.label}</option>);
            return group ? <optgroup key={group} label={group}>{list}</optgroup> : list;
          })}
        </select>
        )}
      </div>
      <Feedback error={error} help={help} />
    </>
  );
}

/** [group, options] in the order given; options without a group come under "". */
function optionGroups(options: Option[]): [string, Option[]][] {
  const groups = new Map<string, Option[]>();
  for (const o of options) groups.set(o.group ?? "", [...(groups.get(o.group ?? "") ?? []), o]);
  return [...groups];
}

type MultiSelectProps = Base & {
  icon?: string;
  value: string[];
  onChange: (value: string[]) => void;
  options: Option[];
  placeholder?: string;
  max?: number;
  /** Search box + A-Z list. */
  searchable?: boolean;
  /** Kept after the A-Z list, unsorted (e.g. "Other (please specify)"). */
  trailing?: Option[];
};

/** Multi-select dropdown: tick several options; the choices show as removable chips in the same box. */
export function MultiSelect({ name, label, required, error, help, icon, value, onChange, options: given, placeholder = "Select", max, searchable, trailing = [] }: MultiSelectProps) {
  const [open, setOpen] = useState(false);
  const [query, setQuery] = useState("");
  const options = [...(searchable ? [...given].sort((a, b) => a.label.localeCompare(b.label, "en", { sensitivity: "base", numeric: true })) : given), ...trailing];
  const q = query.trim().toLowerCase();
  const shown = q ? options.filter((o) => o.label.toLowerCase().includes(q)) : options;
  const boxRef = useRef<HTMLDivElement>(null);
  const toggleRef = useRef<HTMLButtonElement>(null);
  const disabled = !options.length;
  const expanded = open && !disabled;
  const full = max !== undefined && value.length >= max;
  const labelOf = (v: string) => options.find((o) => String(o.value) === v)?.label ?? v;
  const toggle = (v: string) => onChange(value.includes(v) ? value.filter((x) => x !== v) : [...value, v]);

  useEffect(() => {
    if (!open) return;
    const outside = (e: PointerEvent) => { if (!boxRef.current?.contains(e.target as Node)) setOpen(false); };
    document.addEventListener("pointerdown", outside);
    return () => document.removeEventListener("pointerdown", outside);
  }, [open]);

  return (
    <>
      <Label name={name} label={label} required={required} />
      <div
        ref={boxRef}
        className="ms-root"
        onKeyDown={(e) => { if (e.key === "Escape" && open) { e.stopPropagation(); setOpen(false); toggleRef.current?.focus(); } }}
        onBlur={(e) => { if (e.relatedTarget && !e.currentTarget.contains(e.relatedTarget)) setOpen(false); }}
      >
        <div className={`input-group rounded-1 ms-group${disabled ? " is-disabled" : ""}`}>
          {icon && (
            <span className="input-group-text text-blue bg-white">
              <i className={`bi ${icon}`} />
            </span>
          )}
          <div className="ms-box">
            {value.map((v) => (
              <span key={v} className="ms-chip">
                {labelOf(v)}
                <button type="button" aria-label={`Remove ${labelOf(v)}`} onClick={() => onChange(value.filter((x) => x !== v))}>
                  <i className="bi bi-x" aria-hidden="true" />
                </button>
              </span>
            ))}
            <button
              ref={toggleRef}
              type="button"
              id={name}
              className={`ms-toggle${error ? " is-invalid" : ""}`}
              aria-expanded={expanded}
              aria-controls={`${name}-menu`}
              aria-label={`${label}: ${value.length ? value.map(labelOf).join(", ") : placeholder}`}
              disabled={disabled}
              onClick={() => { setQuery(""); setOpen((x) => !x); }}
            >
              <span>{value.length ? "" : placeholder}</span>
              <i className="bi bi-chevron-down" aria-hidden="true" />
            </button>
          </div>
        </div>
        {expanded && (
          <div className="ms-menu" id={`${name}-menu`} role="group" aria-label={label}>
            {searchable && (
              <div className="ms-search">
                <i className="bi bi-search" aria-hidden="true" />
                <input type="search" autoFocus placeholder="Type to search…" aria-label={`Search ${label}`} value={query} onChange={(e) => setQuery(e.target.value)} />
              </div>
            )}
            {searchable && !shown.length && <div className="ms-none">No match found</div>}
            {shown.map((o) => {
              const v = String(o.value);
              const on = value.includes(v);
              return (
                <label key={v} className="ms-option">
                  <input type="checkbox" checked={on} disabled={!on && full} onChange={() => toggle(v)} />
                  {o.label}
                </label>
              );
            })}
          </div>
        )}
      </div>
      <Feedback error={error} help={help} />
    </>
  );
}

type TextAreaProps = Base & {
  value: string | null | undefined;
  onChange: (value: string) => void;
  rows?: number;
  placeholder?: string;
  maxLength?: number;
};

export function TextArea({ name, label, required, error, help, value, onChange, rows = 4, placeholder, maxLength }: TextAreaProps) {
  return (
    <>
      <Label name={name} label={label} required={required} />
      <textarea
        name={name}
        id={name}
        className={`form-control${error ? " is-invalid" : ""}`}
        rows={rows}
        placeholder={placeholder}
        aria-label={label}
        value={value ?? ""}
        maxLength={maxLength}
        onChange={(e) => onChange(e.target.value)}
        required={required}
      />
      <Feedback error={error} help={help} />
    </>
  );
}

type FileInputProps = Base & {
  icon?: string;
  accept?: string;
  multiple?: boolean;
  onChange: (files: File[]) => void;
  /** Link to the file already stored (edit forms). */
  currentUrl?: string | null;
  currentLabel?: string;
  /** Largest allowed file in MB, checked before submit (lib/form-check). */
  maxSizeMb?: number;
  /** Key this field's error is shown under, when it differs from `name` (lib/form-check). */
  errorKey?: string;
};

export function FileInput({ name, label, required, error, help, icon = "bi-upload", accept, multiple, onChange, currentUrl, currentLabel = "View current file", maxSizeMb, errorKey }: FileInputProps) {
  return (
    <>
      <Label name={name} label={label} required={required} />
      <div className="input-group rounded-1 file-upload-group">
        <span className="input-group-text text-blue bg-white">
          <i className={`bi ${icon}`} />
        </span>
        <input
          type="file"
          name={name}
          id={name}
          className={`form-control${error ? " is-invalid" : ""}`}
          accept={accept}
          multiple={multiple}
          aria-label={label}
          aria-invalid={!!error || undefined}
          // Required only while nothing is on record yet (an edit keeps the stored file).
          required={required && !currentUrl}
          data-max-mb={maxSizeMb}
          data-error-key={errorKey}
          onChange={(e) => onChange(Array.from(e.target.files ?? []))}
        />
      </div>
      {currentUrl && (
        <a href={currentUrl} target="_blank" rel="noopener noreferrer" className="small d-inline-block mt-1">
          <i className="bi bi-box-arrow-up-right me-1" />
          {currentLabel}
        </a>
      )}
      <Feedback error={error} help={help} />
    </>
  );
}

/** "Please correct the highlighted fields." while a form has field errors (as on the Registration page). */
export function FormErrorNote({ errors, className = "" }: { errors: Record<string, string[] | undefined>; className?: string }) {
  if (!Object.values(errors).some((e) => e?.length)) return null;
  return (
    <div className={`alert alert-danger py-2 ${className}`} role="alert">
      <i className="bi bi-exclamation-circle me-2" aria-hidden="true" />Please correct the highlighted fields.
    </div>
  );
}

/** Form-level error list, like `@if ($errors->any())` on createEdit pages. */
export function ErrorList({ errors, message }: { errors: Record<string, string[]>; message?: string | null }) {
  const all = Object.values(errors).flat();
  if (!all.length && !message) return null;
  return (
    <div className="alert alert-danger" role="alert">
      {all.length ? (
        <ul className="mb-0">
          {all.map((e, i) => (
            <li key={i}>{e}</li>
          ))}
        </ul>
      ) : (
        message
      )}
    </div>
  );
}
