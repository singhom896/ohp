"use client";

// Account Suspend / Revoke panel, shown on the artist and Engagement Partner detail pages.
// The API decides who may act (GET /account-status/{id} answers 403 to everyone else, and
// then nothing is shown): Super Admin for artists and partners, ZCC for the artists and partners of its own States / UTs, Cultural Centres the artists who chose them and all partners.
// Restoring a revoked account is for the Super Admin only.
import { useEffect, useState } from "react";
import { http } from "@/lib/api/http";
import { useApiData } from "../crud/useApi";
import { formatDate } from "../crud/common";
import { failure, success } from "../ui/alerts";

type Action = "suspend" | "reinstate" | "revoke" | "restore";
type History = { id: number; action: string; old_status: string | null; new_status: string | null; reason: string | null; until: string | null; at: string; by: string | null; by_role: string | null };
export type AccountStatusData = {
  status: "active" | "suspended" | "revoked"; reason: string | null; until: string | null; since: string | null;
  user_id: number; role_id: number; actions: Action[]; history: History[];
};

const BADGE: Record<string, [string, string]> = {
  active: ["Active", "bg-success"],
  suspended: ["Suspended", "bg-warning text-dark"],
  revoked: ["Revoked", "bg-danger"],
};

const BUTTON: Record<Action, [string, string, string]> = {
  suspend: ["Suspend", "btn-outline-warning", "bi-pause-circle"],
  reinstate: ["Suspension Revoke", "btn-success", "bi-play-circle"],
  revoke: ["Revoke", "btn-outline-danger", "bi-x-octagon"],
  restore: ["Restore Account", "btn-success", "bi-arrow-counterclockwise"],
};

/** Small coloured badge for list rows ("active" shows nothing unless `showActive`). */
export function AccountStatusBadge({ status, showActive = false }: { status?: string | null; showActive?: boolean }) {
  if (!status || (status === "active" && !showActive)) return null;
  const [text, cls] = BADGE[status] ?? [status, "bg-secondary"];
  return <span className={`badge ${cls}`}>{text}</span>;
}

/** Panel with the current status, the allowed actions and the history. Renders nothing without access. */
export function AccountStatusPanel({ userId, onChange }: { userId: number | string; onChange?: () => void }) {
  const { data, error, reload } = useApiData<AccountStatusData>(`/account-status/${encodeURIComponent(String(userId))}`);
  const [action, setAction] = useState<Action | null>(null);

  if (error || !data) return null;
  if (data.status === "active" && data.actions.length === 0) return null;

  const [label, cls] = BADGE[data.status] ?? [data.status, "bg-secondary"];
  return (
    <section className="oh-card oh-panel ar-panel mb-3">
      <div className="oh-panel-head">
        <h2><i className="bi bi-shield-exclamation" aria-hidden="true" /> Account Status</h2>
        <span className={`badge ${cls} fs-6`}>{label}</span>
      </div>

      {data.status !== "active" && (
        <div className={`alert ${data.status === "revoked" ? "alert-danger" : "alert-warning"} py-2 mb-3`} role="status">
          <strong>{data.status === "revoked" ? "Revoked" : "Suspended"}</strong>
          {data.since && <> on {formatDate(data.since, true)}</>}
          {data.until && <> until <strong>{formatDate(data.until)}</strong> (lifts automatically after that date)</>}
          {data.reason && <div className="small mt-1">Reason: {data.reason}</div>}
          <div className="small mt-1">The account holder cannot sign in, and the account is hidden from the public directory, partner search and new opportunities.</div>
        </div>
      )}

      {data.actions.length > 0 ? (
        <div className="d-flex flex-wrap gap-2">
          {data.actions.map((a) => {
            const [text, btn, icon] = BUTTON[a];
            return (
              <button key={a} type="button" className={`btn ${btn} rounded-2`} onClick={() => setAction(a)}>
                <i className={`bi ${icon} me-1`} aria-hidden="true" />{text}
              </button>
            );
          })}
        </div>
      ) : (
        data.status === "revoked" && <p className="small text-muted mb-0">Only the Super Admin can restore a revoked account.</p>
      )}

      {data.history.length > 0 && (
        <details className="mt-3">
          <summary className="small fw-semibold">History ({data.history.length})</summary>
          <div className="table-responsive mt-2">
            <table className="table table-sm table-bordered small mb-0">
              <thead><tr><th>Date</th><th>Action</th><th>By</th><th>Reason / Note</th></tr></thead>
              <tbody>
                {data.history.map((h) => (
                  <tr key={h.id}>
                    <td className="text-nowrap">{formatDate(h.at, true)}</td>
                    <td className="text-capitalize">{h.action}{h.until ? ` (until ${formatDate(h.until)})` : ""}</td>
                    <td>{h.by ?? "—"}{h.by_role ? <small className="text-muted"> · {h.by_role}</small> : null}</td>
                    <td className="text-break">{h.reason ?? "—"}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </details>
      )}

      {action && (
        <ActionDialog
          userId={data.user_id}
          action={action}
          isPartner={data.role_id === 11}
          onClose={() => setAction(null)}
          onDone={() => {
            setAction(null);
            reload();
            onChange?.();
          }}
        />
      )}
    </section>
  );
}

function ActionDialog({ userId, action, isPartner, onClose, onDone }: { userId: number; action: Action; isPartner: boolean; onClose: () => void; onDone: () => void }) {
  const [reason, setReason] = useState("");
  const [until, setUntil] = useState("");
  const [confirm, setConfirm] = useState(false);
  const [busy, setBusy] = useState(false);
  const [errors, setErrors] = useState<Record<string, string>>({});
  const needsReason = action === "suspend" || action === "revoke";
  const today = new Date().toISOString().slice(0, 10);
  const who = isPartner ? "partner" : "artist";

  useEffect(() => {
    const onKey = (e: KeyboardEvent) => e.key === "Escape" && !busy && onClose();
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [busy, onClose]);

  const title = { suspend: "Suspend Account", reinstate: "Suspension Revoke", revoke: "Revoke Account", restore: "Restore Account" }[action];
  const intro = {
    suspend: `The ${who} can still sign in and view the account, but cannot make any changes until the suspension is revoked or its end date passes. The profile is hidden from the public directory, partner search and new opportunities. Nothing is deleted.`,
    reinstate: `The ${who} can sign in again and the profile becomes visible again (subject to their own directory consent).`,
    revoke: `Revoking cancels the account: the ${who} is signed out at once and can no longer sign in, and the profile is hidden everywhere. Records are kept. Only the Super Admin can restore a revoked account.`,
    restore: `The revoked account becomes usable again and the ${who} can sign in.`,
  }[action];

  async function submit(e: React.FormEvent) {
    e.preventDefault();
    const errs: Record<string, string> = {};
    if (needsReason && !reason.trim()) errs.reason = "Please give the reason; it is shown to the account holder.";
    if (action === "revoke" && !confirm) errs.confirm = "Please confirm that you want to revoke this account.";
    setErrors(errs);
    if (Object.keys(errs).length) return;

    setBusy(true);
    try {
      const res = await http.post(`/account-status/${userId}`, {
        action,
        reason: reason.trim() || null,
        until: action === "suspend" && until ? until : null,
        ...(action === "revoke" ? { confirm: true } : {}),
      });
      const done = { suspend: "Suspended Successfully", reinstate: "Suspension Revoked Successfully", revoke: "Revoked Successfully", restore: "Restored Successfully" }[action];
      await success(res.message, done, action === "suspend" || action === "revoke" ? "warning" : "success");
      onDone();
    } catch (err) {
      await failure(err);
    } finally {
      setBusy(false);
    }
  }

  return (
    <>
      <div className="modal d-block" tabIndex={-1} role="dialog" aria-modal="true" aria-labelledby="as-title">
        <div className="modal-dialog">
          <form className="modal-content" onSubmit={submit} noValidate>
            <div className="modal-header">
              <h5 className="modal-title" id="as-title">{title}</h5>
              <button type="button" className="btn-close" aria-label="Close" onClick={onClose} disabled={busy} />
            </div>
            <div className="modal-body">
              <p className="small text-muted">{intro}</p>
              <div className="mb-3">
                <label className="form-label" htmlFor="as-reason">
                  {needsReason ? "Reason" : "Note"} {needsReason ? <span className="text-danger">*</span> : <small className="text-muted">(optional)</small>}
                </label>
                <textarea id="as-reason" className={`form-control ${errors.reason ? "is-invalid" : ""}`} rows={3} maxLength={2000} value={reason} onChange={(e) => setReason(e.target.value)} />
                <div className="form-text">Shown to the account holder in the email and notification.</div>
                {errors.reason && <div className="invalid-feedback d-block">{errors.reason}</div>}
              </div>
              {action === "suspend" && (
                <div className="mb-3">
                  <label className="form-label" htmlFor="as-until">Suspend until <small className="text-muted">(optional)</small></label>
                  <input id="as-until" type="date" className="form-control" min={today} value={until} onChange={(e) => setUntil(e.target.value)} />
                  <div className="form-text">Leave empty to suspend until you lift it. With a date, the account works again from the next day.</div>
                </div>
              )}
              {action === "revoke" && (
                <div className="form-check">
                  <input id="as-confirm" type="checkbox" className={`form-check-input ${errors.confirm ? "is-invalid" : ""}`} checked={confirm} onChange={(e) => setConfirm(e.target.checked)} />
                  <label className="form-check-label" htmlFor="as-confirm">I understand that this {who} will lose access to the portal.</label>
                  {errors.confirm && <div className="invalid-feedback d-block">{errors.confirm}</div>}
                </div>
              )}
            </div>
            <div className="modal-footer">
              <button type="button" className="btn btn-outline-secondary rounded-2" onClick={onClose} disabled={busy}>Cancel</button>
              <button type="submit" className={`btn ${action === "revoke" ? "btn-danger" : action === "suspend" ? "btn-warning" : "btn-success"} rounded-2`} disabled={busy}>
                {busy && <span className="spinner-border spinner-border-sm me-1" aria-hidden="true" />}
                {title}
              </button>
            </div>
          </form>
        </div>
      </div>
      <div className="modal-backdrop show" />
    </>
  );
}
