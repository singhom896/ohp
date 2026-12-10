"use client";

import { useEffect, useRef } from "react";

/**
 * Popup for a form or a detail view; may open on top of another popup (z-index above
 * Bootstrap's modal, below SweetAlert's 1060). Esc closes it unless a dialog opened
 * inside it is showing (that one handles Esc itself).
 */
export default function FormDialog({ title, icon, size = "lg", onClose, children }: {
  title: string; icon?: string; size?: "lg" | "xl" | "full"; onClose: () => void; children: React.ReactNode;
}) {
  const ref = useRef<HTMLDivElement>(null);
  useEffect(() => {
    const onKey = (e: KeyboardEvent) => e.key === "Escape" && !document.querySelector(".swal2-container")
      && !ref.current?.querySelector(".modal-body .modal.d-block") && onClose();
    window.addEventListener("keydown", onKey);
    const body = document.body.classList;
    const had = body.contains("modal-open");
    body.add("modal-open");
    return () => {
      window.removeEventListener("keydown", onKey);
      if (!had) body.remove("modal-open");
    };
  }, [onClose]);

  return (
    <>
      <div ref={ref} className="modal d-block oh-form-dialog" style={{ zIndex: 1058 }} role="dialog" aria-modal="true" aria-label={title} tabIndex={-1} onClick={(e) => e.target === e.currentTarget && onClose()}>
        <div className={`modal-dialog ${size === "full" ? "oh-dialog-full" : `modal-${size}`} modal-dialog-centered modal-dialog-scrollable`}>
          <div className="modal-content">
            <div className="modal-header">
              <h2 className="modal-title h5">{icon && <i className={`bi ${icon} me-2`} aria-hidden="true" />}{title}</h2>
              <button type="button" className="btn-close" aria-label="Close" onClick={onClose} />
            </div>
            <div className="modal-body">{children}</div>
          </div>
        </div>
      </div>
      <div className="modal-backdrop show" style={{ zIndex: 1057 }} />
    </>
  );
}
