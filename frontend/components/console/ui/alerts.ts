// SweetAlert2 dialogs used by the panel: wine side panel with the icon, cream body
// (styles/console/theme.css .oh-swal).
// Imported lazily so the library never runs during server rendering.
import { ApiError } from "@/lib/api/client";

const icon = (name: string) => `<i class="bi ${name}" aria-hidden="true"></i>`;

async function swal() {
  return (await import("sweetalert2")).default.mixin({
    width: 480,
    buttonsStyling: false,
    customClass: { popup: "oh-swal", confirmButton: "oh-swal-ok", cancelButton: "oh-swal-cancel" },
  });
}

export async function confirmAction(title: string, text: string, confirmButtonText = "Yes, update"): Promise<boolean> {
  const Swal = await swal();
  const r = await Swal.fire({ title, text, icon: "question", iconHtml: icon("bi-question-lg"), showCancelButton: true, confirmButtonText, cancelButtonText: "Cancel" });
  return r.isConfirmed;
}

export async function confirmDelete(what = "this record"): Promise<boolean> {
  const Swal = await swal();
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

export async function success(message: string, title = "Updated!") {
  const Swal = await swal();
  await Swal.fire({ title, text: message, icon: "success", iconHtml: icon("bi-check-lg") });
}

export async function failure(e: unknown, title = "Error!") {
  const Swal = await swal();
  const message = e instanceof ApiError ? e.message : e instanceof Error ? e.message : "Something went wrong!";
  await Swal.fire({ title, text: message, icon: "error", iconHtml: icon("bi-x-lg") });
}

/** Text prompt (e.g. rejection remarks). Returns null when cancelled. */
export async function promptText(title: string, label: string, required: boolean): Promise<string | null> {
  const Swal = await swal();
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
