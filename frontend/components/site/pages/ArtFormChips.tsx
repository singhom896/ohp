"use client";

// Sub art forms on an Art Forms page card: at most 3 lines, then "View More"
// opens a popup with the full list of that art form (searchable).
import Link from "next/link";
import { useEffect, useLayoutEffect, useRef, useState } from "react";

export default function ArtFormChips({ name, forms, href }: { name: string; forms: string[]; href: string }) {
  const listRef = useRef<HTMLUListElement>(null);
  const [overflow, setOverflow] = useState(false);
  const [open, setOpen] = useState(false);

  // The list is clipped to 3 lines in CSS; show "View More" only when something is hidden.
  useLayoutEffect(() => {
    const el = listRef.current;
    if (!el) return;
    const check = () => setOverflow(el.scrollHeight > el.clientHeight + 1);
    check();
    const ro = new ResizeObserver(check);
    ro.observe(el);
    return () => ro.disconnect();
  }, [forms]);

  return (
    <>
      <ul ref={listRef} className="op-chips op-chips-clamp" aria-label={`${name} forms`}>
        {forms.map((f) => <li key={f}>{f}</li>)}
      </ul>
      {overflow && (
        <button type="button" className="op-more" onClick={() => setOpen(true)} aria-haspopup="dialog">
          View More <span>({forms.length})</span> <i className="bi bi-chevron-right" aria-hidden="true" />
        </button>
      )}
      {open && <ArtFormDialog name={name} forms={forms} href={href} onClose={() => setOpen(false)} />}
    </>
  );
}

function ArtFormDialog({ name, forms, href, onClose }: { name: string; forms: string[]; href: string; onClose: () => void }) {
  const [q, setQ] = useState("");
  const search = q.trim().toLowerCase();
  const shown = search ? forms.filter((f) => f.toLowerCase().includes(search)) : forms;

  useEffect(() => {
    const onKey = (e: KeyboardEvent) => e.key === "Escape" && onClose();
    window.addEventListener("keydown", onKey);
    const body = document.body.style;
    const prev = body.overflow;
    body.overflow = "hidden";
    return () => { window.removeEventListener("keydown", onKey); body.overflow = prev; };
  }, [onClose]);

  return (
    <>
      <div className="modal d-block op-af-modal" role="dialog" aria-modal="true" aria-label={name} tabIndex={-1} onClick={(e) => e.target === e.currentTarget && onClose()}>
        <div className="modal-dialog modal-lg modal-dialog-centered modal-dialog-scrollable">
          <div className="modal-content">
            <div className="modal-header">
              <h2 className="modal-title">{name} <small>{forms.length} sub art forms</small></h2>
              <button type="button" className="btn-close" aria-label="Close" onClick={onClose} />
            </div>
            <div className="modal-body">
              {forms.length > 12 && (
                <input type="search" className="form-control mb-3" placeholder="Search sub art forms" aria-label="Search sub art forms"
                  value={q} onChange={(e) => setQ(e.target.value)} autoFocus />
              )}
              {shown.length ? (
                <ul className="op-chips m-0" aria-label={`${name} forms`}>
                  {shown.map((f) => <li key={f}>{f}</li>)}
                </ul>
              ) : <p className="text-muted mb-0">No sub art form matches “{q}”.</p>}
            </div>
            <div className="modal-footer">
              <Link className="op-link" href={href}>View artists <i className="bi bi-arrow-right" aria-hidden="true" /></Link>
            </div>
          </div>
        </div>
      </div>
      <div className="modal-backdrop show" />
    </>
  );
}
