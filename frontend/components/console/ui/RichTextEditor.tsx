"use client";

// Rich-text (HTML) field for console forms. CKEditor 5 is large and needs the
// browser, so it is loaded on demand: only pages that show this field download
// it, and nothing of it runs during server rendering.
import dynamic from "next/dynamic";
import type { CkApi, CkToolbar } from "./CkEditorInner";

const CkEditorInner = dynamic(() => import("./CkEditorInner"), {
  ssr: false,
  loading: () => (
    <div className="ck-loading">
      <span className="spinner-border spinner-border-sm me-2" aria-hidden="true" />
      Loading editor…
    </div>
  ),
});

type Props = {
  name: string;
  label: string;
  value: string;
  onChange: (html: string) => void;
  required?: boolean;
  error?: string;
  help?: React.ReactNode;
  /** "email": smaller toolbar for email templates. */
  toolbar?: CkToolbar;
  /** Filled once the editor is ready: insert text at the cursor. */
  apiRef?: React.MutableRefObject<CkApi | null>;
};

export default function RichTextEditor({ name, label, value, onChange, required, error, help, toolbar, apiRef }: Props) {
  return (
    <>
      <label htmlFor={name} className="form-label fw-bold mb-2">
        {label}{" "}
        {required && (
          <sup className="text-danger" aria-hidden="true">
            *
          </sup>
        )}
      </label>
      <CkEditorInner id={name} value={value} onChange={onChange} invalid={!!error} toolbar={toolbar} apiRef={apiRef} />
      {help && <small className="text-muted d-block">{help}</small>}
      {error && <small className="text-danger d-block">{error}</small>}
    </>
  );
}
