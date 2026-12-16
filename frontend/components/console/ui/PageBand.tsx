import Link from "next/link";

/**
 * Page title as the maroon band of the form cards (FormCard): icon, title, one
 * line of help and the page's main buttons. Used by the Engagement Partner
 * pages. Styles: .pt-band in styles/console/theme.css.
 */
export default function PageBand({ title, icon, subtitle, backHref, children }: {
  title: string;
  icon: string;
  subtitle?: React.ReactNode;
  backHref?: string;
  /** Buttons on the right. */
  children?: React.ReactNode;
}) {
  return (
    <header className="pf-shell-head pt-band">
      <span className="pf-shell-icon" aria-hidden="true"><i className={`bi ${icon}`} /></span>
      <div className="pt-band-text">
        <h1>{title}</h1>
        {subtitle && <p>{subtitle}</p>}
      </div>
      {(children || backHref) && (
        <div className="pt-band-actions">
          {children}
          {backHref && <Link href={backHref} className="pf-shell-back"><i className="bi bi-arrow-left" aria-hidden="true" /> Back</Link>}
        </div>
      )}
    </header>
  );
}
