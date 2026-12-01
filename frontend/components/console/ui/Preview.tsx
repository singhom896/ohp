// Cards used by the admin preview pages (artist, event). Styles: .pv-* in theme.css.

export type Row = [string, React.ReactNode];

export function PreviewCard({ icon, title, children }: { icon: string; title: string; children: React.ReactNode }) {
  return (
    <section className="ap-section">
      <header className="ap-section-head">
        <i className={`bi ${icon}`} aria-hidden="true" />
        <div><h2>{title}</h2></div>
      </header>
      {children}
    </section>
  );
}

export function RowGrid({ rows, wide }: { rows: Row[]; wide?: boolean }) {
  return (
    <dl className={`pv-grid${wide ? " wide" : ""}`}>
      {rows.map(([k, v]) => (
        <div key={k} className={typeof v === "string" && v.length > 70 ? "pv-full" : undefined}>
          <dt>{k}</dt>
          <dd className={v === "—" ? "pv-empty" : undefined}>{v}</dd>
        </div>
      ))}
    </dl>
  );
}
