import Link from "next/link";

// Designer card shared by every console add / edit form (same look as
// Update Profile): maroon header band with icon, page title and an optional
// Back button; cream section panels; footer bar for the buttons.
// Styles: .pf-* in styles/console/theme.css.
//
//   <FormCard title="Create Banner" icon="bi-plus-square" backHref="/admin/banners">
//     <form className="form-box pf-form" ...>
//       <FormSection title="Details" icon="bi-card-text">...fields (col-md-6)...</FormSection>
//       <FormFooter>...buttons...</FormFooter>
//     </form>
//   </FormCard>

export default function FormCard({ title, icon = "bi-pencil-square", backHref, children }: {
  title: string;
  icon?: string;
  backHref?: string;
  children: React.ReactNode;
}) {
  return (
    <div className="pf-shell">
      <div className="pf-shell-head">
        <span className="pf-shell-icon" aria-hidden="true"><i className={`bi ${icon}`} /></span>
        <div className="me-auto">
          <h1>{title}</h1>
        </div>
        {backHref && (
          <Link href={backHref} className="pf-shell-back">
            <i className="bi bi-arrow-left" aria-hidden="true" /> Back
          </Link>
        )}
      </div>
      {children}
    </div>
  );
}

/** Cream panel with an icon heading; put the fields in a Bootstrap row inside. */
export function FormSection({ title, icon = "bi-card-text", extra, children }: {
  title: string;
  icon?: string;
  /** Shown next to the heading, e.g. a "Cannot be changed" tag. */
  extra?: React.ReactNode;
  children: React.ReactNode;
}) {
  return (
    <fieldset className="pf-section">
      <legend>
        <i className={`bi ${icon}`} aria-hidden="true" />
        {title}
        {extra}
      </legend>
      {children}
    </fieldset>
  );
}

/** Footer bar: note on the left (default "* Required fields"), buttons on the right. */
export function FormFooter({ note, children }: { note?: React.ReactNode; children: React.ReactNode }) {
  return (
    <div className="pf-actions">
      <span className="small text-muted">
        {note ?? (<><span className="text-danger">*</span> Required fields</>)}
      </span>
      <div className="d-flex flex-wrap gap-3">{children}</div>
    </div>
  );
}
