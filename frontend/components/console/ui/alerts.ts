// SweetAlert2 dialogs used by the panel: coloured side panel with the icon (one
// colour per Tone), cream body
// (styles/console/theme.css .oh-swal).
// Imported lazily so the library never runs during server rendering.
import { ApiError } from "@/lib/api/client";

const icon = (name: string) => `<i class="bi ${name}" aria-hidden="true"></i>`;

/** Colour of the popup: green, amber, orange, red, blue, maroon. */
export type Tone = "success" | "pending" | "warning" | "alert" | "info" | "delete";
const SUCCESS_ICON: Record<Tone, string> = { success: "bi-check-lg", pending: "bi-hourglass-split", warning: "bi-exclamation-lg", alert: "bi-x-lg", info: "bi-info-lg", delete: "bi-trash" };

async function swal(tone: Tone) {
  return (await import("sweetalert2")).default.mixin({
    width: 480,
    buttonsStyling: false,
    customClass: { popup: `oh-swal oh-swal-${tone}`, confirmButton: "oh-swal-ok", cancelButton: "oh-swal-cancel" },
  });
}

export async function confirmAction(title: string, text: string, confirmButtonText = "Yes, update", tone: Tone = "pending"): Promise<boolean> {
  const Swal = await swal(tone);
  const r = await Swal.fire({ title, text, icon: "question", iconHtml: icon("bi-question-lg"), showCancelButton: true, confirmButtonText, cancelButtonText: "Cancel" });
  return r.isConfirmed;
}

export async function confirmDelete(what = "this record"): Promise<boolean> {
  const Swal = await swal("delete");
  const r = await Swal.fire({
    title: "Are you sure?",
    text: `Do you want to delete ${what}? This cannot be undone.`,
    icon: "warning",
    iconHtml: icon("bi-trash"),
    showCancelButton: true,
    confirmButtonText: "Yes, delete",
    cancelButtonText: "Cancel",
  });
  return r.isConfirmed;
}

/** Taking a person out of a list (e.g. a group member): nothing is deleted. */
export async function confirmRemove(title: string, text: string): Promise<boolean> {
  const Swal = await swal("warning");
  const r = await Swal.fire({ title, text, icon: "warning", iconHtml: icon("bi-person-dash"), showCancelButton: true, confirmButtonText: "Yes, remove", cancelButtonText: "Cancel" });
  return r.isConfirmed;
}

/** Result of a request. Pass a tone when the outcome is not simply "done" (sent for review, rejected...). */
export async function success(message: string, title = "Updated!", tone: Tone = "success") {
  const Swal = await swal(tone);
  await Swal.fire({ title, text: message, icon: "success", iconHtml: icon(SUCCESS_ICON[tone]) });
}

export const deleted = (message: string) => success(message, "Deleted!", "delete");

export async function failure(e: unknown, title = "Error!") {
  const Swal = await swal("alert");
  const message = e instanceof ApiError ? e.message : e instanceof Error ? e.message : "Something went wrong!";
  await Swal.fire({ title, text: message, icon: "error", iconHtml: icon("bi-x-lg") });
}

/** Text prompt (e.g. rejection remarks). Returns null when cancelled. A required reason means a negative action, so it is a warning. */
export async function promptText(title: string, label: string, required: boolean): Promise<string | null> {
  const Swal = await swal(required ? "warning" : "info");
  const r = await Swal.fire({
    title,
    icon: "info",
    iconHtml: icon("bi-pencil"),
    input: "textarea",
    inputLabel: label,
    inputAttributes: { maxlength: "5000" },
    showCancelButton: true,
    confirmButtonText: "Submit",
    inputValidator: (v) => (required && !v.trim() ? "This field is required." : undefined),
  });
  return r.isConfirmed ? String(r.value ?? "") : null;
}

/** One-button message with a custom body, opened from an effect. Returns the cleanup that closes it. */
export function notice(title: string, body: HTMLElement, iconName: string, confirmButtonText: string, onClose: () => void): () => void {
  let live = true;
  let closePopup = () => {};
  swal("pending").then((Swal) => {
    if (!live) return;
    closePopup = () => { if (Swal.getPopup()?.contains(body)) Swal.close(); };
    return Swal.fire({ title, html: body, icon: "info", iconHtml: icon(iconName), confirmButtonText, showCloseButton: true }).then(() => {
      if (live) onClose();
    });
  }).catch(() => { if (live) onClose(); });
  return () => {
    live = false;
    closePopup();
  };
}
