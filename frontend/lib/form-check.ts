// Client-side form checks, run before anything is sent to the API.
//
// Reads the rules already on the inputs (required, maxLength / minLength,
// type="email" / "url" / "number", pattern, min / max, file accept) plus
// data-max-mb on file inputs, and turns them into the same error shape the
// API returns: { [field name]: [message] }. Forms keep their noValidate
// attribute so the browser's own bubbles never show; the messages appear
// under each field like server errors do.
//
//   const errs = checkForm(form, { skipRequired: isDraft });
//   if (!applyErrors(form, errs, setErrors)) return;   // stop: errors shown
//
// liveCheck(setErrors) on <form>: like the Login / Registration pages, errors
// show on submit, then each field is re-checked live while it is corrected.

export type FieldErrors = Record<string, string[]>;
type Setter = (fn: (cur: FieldErrors) => FieldErrors) => void;
type Control = HTMLInputElement | HTMLSelectElement | HTMLTextAreaElement;

const isControl = (el: Element | null): el is Control =>
  el instanceof HTMLInputElement || el instanceof HTMLSelectElement || el instanceof HTMLTextAreaElement;

/**
 * Error key for a control: its data-error-key when the form shows that field's
 * error under another key (e.g. award_certificate_0 -> awards.0.certificate),
 * else the name ("files[]" -> "files").
 */
const keyOf = (el: Control) => el.dataset.errorKey || el.name.replace(/\[\]$/, "");

function labelOf(el: Control): string {
  const byFor = el.id ? el.form?.querySelector(`label[for="${CSS.escape(el.id)}"]`) : null;
  const text = (byFor?.textContent ?? el.getAttribute("aria-label") ?? el.getAttribute("placeholder") ?? "")
    .replace(/\*/g, "").replace(/\(optional\)/i, "").replace(/\s+/g, " ").trim();
  return text || "this field";
}

const skip = (el: Control) =>
  !el.name || el.disabled || (el instanceof HTMLInputElement && (["hidden", "submit", "button", "reset", "image"].includes(el.type) || el.readOnly))
  || !!el.closest("[data-no-check]");

/** Matches a file against an accept list such as ".jpg,.png" or "image/*,application/pdf". */
function accepted(file: File, accept: string): boolean {
  const name = file.name.toLowerCase();
  const type = file.type.toLowerCase();
  return accept.split(",").map((a) => a.trim().toLowerCase()).filter(Boolean).some((a) =>
    a.startsWith(".") ? name.endsWith(a) : a.endsWith("/*") ? type.startsWith(a.slice(0, -1)) : type === a);
}

/** Message for one control, or null when it is valid. */
export function fieldMessage(el: Control, opts: { skipRequired?: boolean } = {}): string | null {
  if (skip(el)) return null;
  const label = labelOf(el);
  const v = el.validity;

  if (v.valueMissing) {
    if (opts.skipRequired) return null;
    if (el instanceof HTMLSelectElement) return `Please select the ${label}.`;
    if (el instanceof HTMLInputElement && el.type === "file") return `Please upload the ${label}.`;
    if (el instanceof HTMLInputElement && (el.type === "checkbox" || el.type === "radio")) return el.title || "Please tick this box to continue.";
    return `Please enter the ${label}.`;
  }
  if (v.badInput) return `Enter a valid ${label}.`;
  if (v.typeMismatch) {
    if (el.type === "email") return "Enter a valid email address (e.g. name@example.com).";
    if (el.type === "url") return "Enter a valid link starting with https://.";
    return `Enter a valid ${label}.`;
  }
  if (v.patternMismatch) return el.title || `Enter a valid ${label}.`;
  if (v.tooShort) return `${label} must be at least ${(el as HTMLInputElement).minLength} characters.`;
  if (v.tooLong) return `${label} may not be greater than ${(el as HTMLInputElement).maxLength} characters.`;
  if (v.rangeUnderflow || v.rangeOverflow) {
    const input = el as HTMLInputElement;
    const limit = v.rangeUnderflow ? input.min : input.max;
    if (["date", "datetime-local", "time", "month"].includes(input.type)) {
      const today = todayIso();
      if (v.rangeUnderflow && limit.slice(0, 10) === today && (input.type !== "datetime-local" || limit.endsWith("T00:00"))) return `${label} cannot be in the past.`;
      if (v.rangeOverflow && limit === today) return `${label} cannot be in the future.`;
      return `${label} cannot be ${v.rangeUnderflow ? "before" : "after"} ${showDate(limit)}.`;
    }
    return v.rangeUnderflow ? `${label} must be at least ${limit}.` : `${label} may not be greater than ${limit}.`;
  }
  if (v.stepMismatch) return `Enter a valid ${label}.`;

  // Text typed with only spaces counts as empty for a required field.
  if (el.required && !opts.skipRequired && !(el instanceof HTMLSelectElement) && el.type !== "file" && el.type !== "checkbox"
    && el.type !== "radio" && el.value.trim() === "") return `Please enter the ${label}.`;

  if (el instanceof HTMLInputElement && el.type === "file" && el.files?.length) {
    const maxMb = Number(el.dataset.maxMb || 0);
    for (const f of Array.from(el.files)) {
      if (el.accept && !accepted(f, el.accept)) return `${f.name}: this file type is not allowed for ${label}.`;
      if (maxMb && f.size > maxMb * 1024 * 1024) return `${f.name} is larger than ${maxMb} MB.`;
    }
  }
  return null;
}

/** Every invalid control in the form, first message per field. */
export function checkForm(form: HTMLFormElement, opts: { skipRequired?: boolean } = {}): FieldErrors {
  const out: FieldErrors = {};
  for (const el of Array.from(form.elements)) {
    if (!isControl(el)) continue;
    const key = keyOf(el);
    if (out[key]) continue;
    const m = fieldMessage(el, opts);
    if (m) out[key] = [m];
  }
  return out;
}

/**
 * Shows the errors (merged with any extra, form-specific ones) and moves to the
 * first one. Returns true when there is nothing to fix and the form may be sent.
 */
export function applyErrors(form: HTMLFormElement, errs: FieldErrors, setErrors: (e: FieldErrors) => void, extra: FieldErrors = {}): boolean {
  const all = { ...errs, ...extra };
  if (!Object.keys(all).length) return true;
  setErrors(all);
  window.setTimeout(() => {
    const first = Array.from(form.elements).find((el) => isControl(el) && all[keyOf(el)]) as Control | undefined
      ?? form.querySelector<HTMLElement>(".is-invalid, [aria-invalid='true']");
    first?.scrollIntoView({ behavior: "smooth", block: "center" });
    if (first && "focus" in first) first.focus({ preventScroll: true });
  }, 0);
  return false;
}

/** Validates a form before submit: shows errors and returns false if any. */
export function validateBeforeSubmit(form: HTMLFormElement, setErrors: (e: FieldErrors) => void, opts: { skipRequired?: boolean; extra?: FieldErrors } = {}): boolean {
  // From now on liveCheck re-checks each field as it changes (like the Registration page).
  form.dataset.checked = "1";
  form.dataset.skipRequired = opts.skipRequired ? "1" : "0";
  return applyErrors(form, checkForm(form, opts), setErrors, opts.extra);
}

/**
 * <form {...liveCheck(setErrors)}>: same behaviour as the Login / Registration
 * pages. Nothing is shown while the user first fills the form; once a submit
 * has been attempted (validateBeforeSubmit), every change re-checks that field
 * so its error appears or disappears as they type.
 */
export function liveCheck(setErrors: Setter) {
  const recheck = (e: React.FormEvent<HTMLFormElement>) => {
    const form = e.currentTarget;
    const el = e.target as Element;
    if (form.dataset.checked !== "1" || !isControl(el) || skip(el)) return;
    const key = keyOf(el);
    const m = fieldMessage(el, { skipRequired: form.dataset.skipRequired === "1" });
    setErrors((cur) => {
      if (m) return cur[key]?.[0] === m ? cur : { ...cur, [key]: [m] };
      if (!cur[key]) return cur;
      const next = { ...cur };
      delete next[key];
      return next;
    });
  };
  // Text fields fire input; selects, files and checkboxes fire change.
  return { onInput: recheck, onChange: recheck };
}

/** Today as YYYY-MM-DD in the user's time zone, for <input type="date" min={todayIso()}>. */
export function todayIso(): string {
  const d = new Date();
  return new Date(d.getTime() - d.getTimezoneOffset() * 60000).toISOString().slice(0, 10);
}

/** "2026-12-25" -> "25-12-2026", "2026-12-25T18:30" -> "25-12-2026 18:30" (for messages). */
function showDate(v: string): string {
  const [d, t] = v.split("T");
  const [y, m, day] = d.split("-");
  return day ? `${day}-${m}-${y}${t ? ` ${t}` : ""}` : v;
}
