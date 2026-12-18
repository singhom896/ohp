"use client";

// Generic create/edit page in the designer card (ui/FormCard, same look as
// Update Profile): header with title + Back, one section with the fields two
// per row, footer with Reset + Submit/Update. Server-side validation (422)
// errors are shown under each field, like @error().
import { useEffect, useMemo, useRef, useState } from "react";
import { useRouter } from "next/navigation";
import { http, toFormData } from "@/lib/api/http";
import { ApiError } from "@/lib/api/client";
import { ErrorBox, Loader } from "../ui/PageHeader";
import FormCard, { FormFooter, FormSection } from "../ui/FormCard";
import { ErrorList, FileInput, SelectInput, TextArea, TextInput, type Option } from "../ui/fields";
import { success } from "../ui/alerts";
import { liveCheck, validateBeforeSubmit } from "@/lib/form-check";
import RichTextEditor from "../ui/RichTextEditor";
import { fetchCached, useApiData } from "./useApi";
import { INDIA_COUNTRY_ID } from "./common";
import type { FieldDef, FormConfig, FormContext, Values } from "./types";

type Props = { config: FormConfig; id: number | null };

export default function ResourceForm({ config, id }: Props) {
  const router = useRouter();
  const editing = id !== null;
  const item = useApiData<{ item: Values }>(editing ? `${config.endpoint}/${id}` : null);

  // A child item (its saved parent, whatever is chosen in the form now) goes back to its parent's list.
  const parentId = config.childLists ? item.data?.item?.parent : null;
  const listHref = parentId ? `${config.listHref}?parent_id=${parentId}` : config.listHref;

  const usesCountry = config.fields.some((f) => f.name === "country_id");
  const [lockedCountryId, setLockedCountryId] = useState<number | null>(null);
  useEffect(() => {
    if (!usesCountry) return;
    fetchCached<{ locked_country_id: number | null }>("/lookups/countries")
      .then((d) => setLockedCountryId(d.locked_country_id ?? null))
      .catch(() => undefined);
  }, [usesCountry]);

  const initial = useMemo<Values>(() => {
    const loaded = item.data?.item ? (config.fromItem ? config.fromItem(item.data.item) : item.data.item) : {};
    return { ...config.defaults, ...loaded };
  }, [item.data, config]);

  // Form values start from `initial` and are re-seeded whenever it changes
  // (item loaded, Reset). Adjusted during render instead of in an effect.
  const [seed, setSeed] = useState(initial);
  const [values, setValues] = useState<Values>(initial);
  if (seed !== initial) {
    setSeed(initial);
    setValues(initial);
  }
  // India-only portal: country_id is never chosen, it is always India.
  const effective = usesCountry ? { ...values, country_id: lockedCountryId ?? INDIA_COUNTRY_ID } : values;

  const [files, setFiles] = useState<Record<string, File[]>>({});
  const [errors, setErrors] = useState<Record<string, string[]>>({});
  const [message, setMessage] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);

  const ctx: FormContext = { lockedCountryId, editing };
  const options = useDependentOptions(config.fields, effective);

  const set = (field: FieldDef, value: unknown) => {
    setValues((v) => {
      let next: Values = { ...v, [field.name]: value };
      for (const r of field.resets ?? []) next[r] = "";
      if (field.onSelect) {
        const opts: Option[] = field.optionsFrom ? options[field.name] ?? [] : field.options ?? [];
        next = field.onSelect(opts.find((o) => String(o.value) === String(value)), next, v);
      }
      return config.derive ? config.derive(next, ctx) : next;
    });
  };

  async function submit(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();
    // Check every rule in the browser first; nothing is sent while a field is wrong.
    const extra: Record<string, string[]> = {};
    for (const f of config.fields) {
      if (f.hidden || (f.showIf && !f.showIf(effective))) continue;
      const req = typeof f.required === "function" ? f.required(effective) : !!f.required;
      if (f.type === "checkboxes") {
        if (req && !(effective[f.name] as unknown[] | undefined)?.length) extra[f.name] = [`Please select at least one ${f.label.toLowerCase()}.`];
        continue;
      }
      if (f.type !== "richtext") continue;
      const text = String(effective[f.name] ?? "").replace(/<[^>]*>/g, "").replace(/&nbsp;/g, " ").trim();
      if (req && !text) extra[f.name] = [`Please enter the ${f.label}.`];
    }
    if (!validateBeforeSubmit(e.currentTarget, setErrors, { extra })) {
      setMessage(null);
      return;
    }
    setBusy(true);
    setErrors({});
    setMessage(null);
    try {
      const payload = config.toPayload ? config.toPayload(effective) : effective;
      let body: unknown = payload;
      if (config.multipart) {
        const fd = toFormData(payload);
        for (const [name, list] of Object.entries(files)) {
          const f = config.fields.find((x) => x.name === name);
          list.forEach((file) => fd.append(f?.multiple ? `${name}[]` : name, file));
        }
        body = fd;
      }
      const res = await http.post(editing ? `${config.endpoint}/${id}` : config.endpoint, body);
      await success(res.message, editing ? "Updated!" : "Added!");
      router.push(listHref);
    } catch (err) {
      if (err instanceof ApiError) {
        setErrors(err.errors);
        setMessage(err.message);
      } else {
        setMessage("Something went wrong. Please try again.");
      }
      document.getElementById("maincontent")?.parentElement?.scrollTo({ top: 0, behavior: "smooth" });
    } finally {
      setBusy(false);
    }
  }

  const title = config.title ? config.title(editing) : `${editing ? "Edit" : "Create"} ${config.entity}`;

  const icon = editing ? "bi-pencil-square" : "bi-plus-square";

  if (editing && item.loading && !item.data) return <Loader />;
  if (editing && item.error) {
    return (
      <div className="container-fluid">
        <FormCard title={title} icon={icon} backHref={listHref}>
          <div className="p-4"><ErrorBox message={item.error} /></div>
        </FormCard>
      </div>
    );
  }

  return (
    <div className="container-fluid">
      <ErrorList errors={errors} message={message} />

      <FormCard title={title} icon={icon} backHref={listHref}>
          <form onSubmit={submit} className="form-box pf-form" noValidate {...liveCheck(setErrors)}>
            <FormSection title={`${config.entity} Details`} icon="bi-card-text">
            <div className="row">
              {config.fields.map((f) => {
                if (f.hidden || (f.showIf && !f.showIf(effective))) return null;
                const required = typeof f.required === "function" ? f.required(effective) : !!f.required;
                const err = errors[f.name]?.[0] ?? errors[`${f.name}.0`]?.[0];
                const disabled = (f.name === "country_id" && !!lockedCountryId) || !!f.disabledIf?.(effective, ctx);
                const opts: Option[] = f.optionsFrom ? options[f.name] ?? [] : f.options ?? [];
                const label = f.labelFor?.(effective) ?? f.label;
                const common = { name: f.name, label, required, error: err, help: f.help };

                return (
                  <div key={f.name} className={`${cardCol(f.col)} mb-3`}>
                    {f.type === "select" ? (
                      <SelectInput
                        {...common}
                        icon={f.icon}
                        value={effective[f.name] as string}
                        options={opts}
                        placeholder={f.emptyOption ?? (f.placeholder || `Select ${label}`)}
                        disabled={disabled}
                        searchable={f.searchable}
                        onChange={(v) => set(f, v)}
                      />
                    ) : f.type === "checkboxes" ? (
                      <CheckboxList
                        {...common}
                        options={opts}
                        value={(effective[f.name] as (string | number)[] | undefined) ?? []}
                        onChange={(v) => set(f, v)}
                      />
                    ) : f.type === "richtext" ? (
                      <RichTextEditor
                        {...common}
                        value={(effective[f.name] as string) ?? ""}
                        onChange={(v) => set(f, v)}
                      />
                    ) : f.type === "textarea" ? (
                      <TextArea
                        {...common}
                        value={effective[f.name] as string}
                        rows={f.rows}
                        maxLength={f.maxLength}
                        placeholder={f.placeholder ?? `Enter ${label.toLowerCase()}`}
                        onChange={(v) => set(f, v)}
                      />
                    ) : f.type === "file" ? (
                      <FileInput
                        {...common}
                        required={required && !(f.currentUrlKey && item.data?.item?.[f.currentUrlKey])}
                        icon={f.icon}
                        accept={f.accept}
                        multiple={f.multiple}
                        currentUrl={f.currentUrlKey ? (item.data?.item?.[f.currentUrlKey] as string | null) : null}
                        maxSizeMb={f.maxSizeMb}
                        onChange={(list) => setFiles((x) => ({ ...x, [f.name]: list }))}
                      />
                    ) : (
                      <TextInput
                        {...common}
                        type={f.type}
                        icon={f.icon}
                        value={effective[f.name] as string}
                        placeholder={f.placeholder ?? label}
                        maxLength={f.maxLength}
                        pattern={f.pattern}
                        title={f.patternMessage}
                        min={f.min}
                        max={f.max}
                        disabled={disabled}
                        autoComplete="off"
                        onChange={(v) => set(f, v)}
                      />
                    )}
                  </div>
                );
              })}

              {config.fields.filter((f) => f.preview).map((f) => (
                <ImagePreview
                  key={f.name}
                  label={f.label}
                  file={files[f.name]?.[0]}
                  url={f.currentUrlKey ? (item.data?.item?.[f.currentUrlKey] as string | null) : null}
                />
              ))}
            </div>
            </FormSection>

            <FormFooter>
              <button
                type="reset"
                className="border-btn rounded-2"
                disabled={busy}
                onClick={() => {
                  setValues(initial);
                  setFiles({});
                  setErrors({});
                  setMessage(null);
                }}
              >
                Reset
              </button>
              <button type="submit" className="cms-btn rounded-2" disabled={busy}>
                {busy && <span className="spinner-border spinner-border-sm me-2" aria-hidden="true" />}
                {editing ? "Update" : "Submit"}
              </button>
            </FormFooter>
          </form>
      </FormCard>
    </div>
  );
}

/**
 * Card layout, at most 3 fields per row, from the field's `col`:
 *   small fields (col-*-1…4, or no col)  -> 3 per row on large screens, 2 on tablets
 *   wide fields  (col-*-5…11)            -> 2 per row
 *   full width   (col-*-12)              -> whole row
 */
function cardCol(col?: string): string {
  const span = Number(col?.match(/\bcol(?:-[a-z]+)?-(\d+)\b/)?.[1] ?? 3);
  if (span >= 12) return "col-12";
  if (span <= 4) return "col-md-6 col-lg-4";
  return "col-md-6";
}

/** Several options as checkboxes in a scrollable box. */
function CheckboxList({ name, label, required, error, help, options, value, onChange }: {
  name: string; label: string; required: boolean; error?: string; help?: React.ReactNode;
  options: Option[]; value: (string | number)[]; onChange: (v: string[]) => void;
}) {
  const chosen = new Set(value.map(String));
  const toggle = (v: string) => onChange(chosen.has(v) ? [...chosen].filter((x) => x !== v) : [...chosen, v]);
  return (
    <fieldset id={name}>
      <legend className="form-label fs-6 mb-1">
        {label} {required && <sup className="text-danger" aria-hidden="true">*</sup>}
      </legend>
      <div className={`border rounded-2 p-2${error ? " border-danger" : ""}`} style={{ maxHeight: 220, overflowY: "auto" }}>
        {options.length ? (
          <div className="row g-1">
            {options.map((o) => {
              const v = String(o.value);
              return (
                <div className="col-sm-6 col-lg-4" key={v}>
                  <div className="form-check mb-0">
                    <input className="form-check-input" type="checkbox" id={`${name}-${v}`} checked={chosen.has(v)} onChange={() => toggle(v)} />
                    <label className="form-check-label small" htmlFor={`${name}-${v}`}>{o.label}</label>
                  </div>
                </div>
              );
            })}
          </div>
        ) : (
          <small className="text-muted">Loading…</small>
        )}
      </div>
      {help && <small className="text-muted d-block">{help}</small>}
      {error && <small className="text-danger d-block">{error}</small>}
    </fieldset>
  );
}

/** Current image, or the newly chosen file before it is saved. */
function ImagePreview({ label, file, url }: { label: string; file?: File; url?: string | null }) {
  const ref = useRef<HTMLImageElement>(null);
  const image = file?.type.startsWith("image/") ? file : undefined;
  useEffect(() => {
    if (!image || !ref.current) return;
    const src = URL.createObjectURL(image);
    ref.current.src = src;
    return () => URL.revokeObjectURL(src);
  }, [image]);

  if (!image && !url) return null;
  return (
    <div className="col-12 mb-3">
      <div className="fw-bold mb-2">{image ? `New ${label} (not saved yet)` : `Current ${label}`}</div>
      {/* eslint-disable-next-line @next/next/no-img-element -- uploads are served by the Laravel host */}
      <img key={image ? "new" : "current"} ref={ref} src={image ? undefined : url ?? undefined} alt={label} className="img-fluid rounded-3 border" style={{ maxHeight: 420 }} />
    </div>
  );
}

/** Load options for fields with `optionsFrom`, re-fetching when their URL changes. */
function useDependentOptions(fields: FieldDef[], values: Values): Record<string, Option[]> {
  const urls = fields
    .filter((f) => f.optionsFrom)
    .map((f) => [f.name, f.optionsFrom!.url(values)] as const);
  const key = JSON.stringify(urls);
  const [loaded, setLoaded] = useState<Record<string, { url: string | null; options: Option[] }>>({});

  useEffect(() => {
    let live = true;
    for (const [name, url] of JSON.parse(key) as [string, string | null][]) {
      const field = fields.find((f) => f.name === name)!;
      if (!url) {
        // Deferred: no synchronous state update inside the effect.
        Promise.resolve().then(() => live && setLoaded((l) => ({ ...l, [name]: { url: null, options: [] } })));
        continue;
      }
      fetchCached<unknown>(url)
        .then((d) => live && setLoaded((l) => ({ ...l, [name]: { url, options: field.optionsFrom!.pick(d) } })))
        .catch(() => live && setLoaded((l) => ({ ...l, [name]: { url, options: [] } })));
    }
    return () => {
      live = false;
    };
    // `fields` is static config; `key` captures every URL.
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [key]);

  return Object.fromEntries(Object.entries(loaded).map(([k, v]) => [k, v.options]));
}
