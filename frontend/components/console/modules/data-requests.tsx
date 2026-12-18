"use client";

// Data Requests (DPDP), module /data-requests: Admins and ZCC Nodal Officers
// handle the correction / erasure requests users send from Privacy & Data
// Settings. Completing an erasure request erases the account's personal data.
// Backend: App\Http\Controllers\Api\V1\Console\DataRequestController. Bootstrap 5 only.
import Link from "next/link";
import { useState } from "react";
import { useSearchParams } from "next/navigation";
import { http } from "@/lib/api/http";
import { ApiError } from "@/lib/api/client";
import { useConsole } from "@/context/ConsoleContext";
import { useApiData } from "../crud/useApi";
import { formatDate } from "../crud/common";
import { Pagination } from "../ui/DataTable";
import { ErrorBox, Loader } from "../ui/PageHeader";
import FormCard from "../ui/FormCard";
import { confirmAction, failure, success } from "../ui/alerts";

type Row = {
  id: number; type: "correction" | "erasure"; status: string; user_id: number; regno: string | null; name: string | null;
  account_type: string; fields: string[]; created_at: string; resolved_at: string | null; overdue: boolean;
};
type Detail = Omit<Row, "fields"> & {
  fields: { field: string; label: string; current: string; requested: string }[];
  details: string | null; resolution: string | null; resolved_by: string | null; account_active: boolean;
  record_url: string; ip_address: string | null; retention_notice: string;
};
type ListData = { items: Row[]; meta: { current_page: number; last_page: number; total: number }; counts: { open: number; overdue: number }; due_days: number };

const STATUS_BADGE: Record<string, string> = {
  pending: "text-bg-warning", in_progress: "text-bg-info", completed: "text-bg-success", rejected: "text-bg-danger", withdrawn: "text-bg-secondary",
};
const TYPE_BADGE: Record<string, string> = { correction: "text-bg-primary", erasure: "text-bg-danger" };
const label = (s: string) => s.replace("_", " ");

export function DataRequestList() {
  const params = useSearchParams();
  const [filters, setFilters] = useState({ status: "open", type: "", search: "" });
  const [draft, setDraft] = useState(filters);
  const [page, setPage] = useState(1);
  const [openId, setOpenId] = useState<number | null>(params.get("id") ? Number(params.get("id")) : null);
  const qs = new URLSearchParams({ ...Object.fromEntries(Object.entries(filters).filter(([, v]) => v)), page: String(page) });
  const { data, error, loading, reload } = useApiData<ListData>(`/data-requests?${qs}`);

  return (
    <div className="container-fluid">
      <FormCard title="Data Requests (DPDP)" icon="bi-shield-exclamation">
        <p className="text-muted">
          Correction and account deletion requests from users. Close each request within {data?.due_days ?? 30} days; older open requests are marked overdue.
        </p>
        {data && (
          <div className="d-flex gap-2 mb-3">
            <span className="badge text-bg-warning fs-6">{data.counts.open} open</span>
            {data.counts.overdue > 0 && <span className="badge text-bg-danger fs-6">{data.counts.overdue} overdue</span>}
          </div>
        )}

        <form className="row g-2 align-items-end mb-3" onSubmit={(e) => { e.preventDefault(); setFilters(draft); setPage(1); }}>
          <div className="col-md-3">
            <label className="form-label small" htmlFor="dr-status">Status</label>
            <select id="dr-status" className="form-select" value={draft.status} onChange={(e) => setDraft({ ...draft, status: e.target.value })}>
              <option value="open">Open (pending / in progress)</option>
              <option value="">All</option>
              {["pending", "in_progress", "completed", "rejected", "withdrawn"].map((s) => <option key={s} value={s}>{label(s)}</option>)}
            </select>
          </div>
          <div className="col-md-3">
            <label className="form-label small" htmlFor="dr-type">Type</label>
            <select id="dr-type" className="form-select" value={draft.type} onChange={(e) => setDraft({ ...draft, type: e.target.value })}>
              <option value="">All</option>
              <option value="correction">Correction</option>
              <option value="erasure">Erasure (deletion)</option>
            </select>
          </div>
          <div className="col-md-4">
            <label className="form-label small" htmlFor="dr-search">Search</label>
            <input id="dr-search" className="form-control" placeholder="Request #, registration no. or name" maxLength={100} value={draft.search} onChange={(e) => setDraft({ ...draft, search: e.target.value })} />
          </div>
          <div className="col-md-2 d-grid">
            <button type="submit" className="btn btn-primary"><i className="bi bi-search me-2" />Filter</button>
          </div>
        </form>

        {loading && !data ? <Loader /> : !data ? <ErrorBox message={error ?? "Unable to load the requests."} /> : (
          <>
            <div className="table-responsive">
              <table className="table table-hover align-middle">
                <thead><tr><th>#</th><th>Type</th><th>Account</th><th>Fields</th><th>Received</th><th>Status</th><th /></tr></thead>
                <tbody>
                  {data.items.length === 0 && <tr><td colSpan={7} className="text-center text-muted py-4">No requests found.</td></tr>}
                  {data.items.map((r) => (
                    <tr key={r.id}>
                      <td>{r.id}</td>
                      <td><span className={`badge ${TYPE_BADGE[r.type]}`}>{r.type === "erasure" ? "Erasure" : "Correction"}</span></td>
                      <td><div>{r.name ?? "—"}</div><small className="text-muted">{r.regno ?? `ID ${r.user_id}`} · {r.account_type}</small></td>
                      <td className="small">{r.fields.join(", ") || "—"}</td>
                      <td className="text-nowrap">{formatDate(r.created_at, true)}{r.overdue && <span className="badge text-bg-danger ms-2">Overdue</span>}</td>
                      <td><span className={`badge ${STATUS_BADGE[r.status] ?? "text-bg-light"}`}>{label(r.status)}</span></td>
                      <td className="text-end"><button type="button" className="btn btn-sm btn-outline-info" onClick={() => setOpenId(r.id)}><i className="bi bi-eye me-1" />Open</button></td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
            <Pagination current={data.meta.current_page} pages={data.meta.last_page} onPage={setPage} />
          </>
        )}
      </FormCard>

      {openId !== null && <RequestDialog id={openId} onClose={() => setOpenId(null)} onChanged={reload} />}
    </div>
  );
}

function RequestDialog({ id, onClose, onChanged }: { id: number; onClose: () => void; onChanged: () => void }) {
  const { href, can } = useConsole();
  const { data, error, loading, setData } = useApiData<Detail>(`/data-requests/${id}`);
  const [resolution, setResolution] = useState("");
  const [confirmErase, setConfirmErase] = useState(false);
  const [errors, setErrors] = useState<Record<string, string[]>>({});
  const [busy, setBusy] = useState(false);
  const open = data && ["pending", "in_progress"].includes(data.status);
  const canEdit = can("/data-requests", "edit");

  async function act(status: "in_progress" | "completed" | "rejected") {
    if (!data) return;
    const errs: Record<string, string[]> = {};
    if (status !== "in_progress" && !resolution.trim()) errs.resolution = ["Record the outcome / reason; it is shown to the user."];
    if (status === "completed" && data.type === "erasure" && !confirmErase) errs.confirm_erasure = ["Confirm the erasure first."];
    setErrors(errs);
    if (Object.keys(errs).length) return;
    if (status === "completed" && data.type === "erasure"
      && !(await confirmAction("Erase this account?", "The account will be closed and its personal data and identity documents deleted. This cannot be undone.", "Yes, erase", "alert"))) return;

    setBusy(true);
    try {
      const res = await http.patch<Detail>(`/data-requests/${id}`, { status, resolution: resolution.trim() || undefined, confirm_erasure: confirmErase || undefined });
      setData(res.data);
      onChanged();
      await success(res.message, "Updated");
    } catch (ex) {
      if (ex instanceof ApiError && Object.keys(ex.errors).length) setErrors(ex.errors);
      else await failure(ex);
    } finally {
      setBusy(false);
    }
  }

  return (
    <>
      <div className="modal d-block" tabIndex={-1} role="dialog" aria-modal="true" aria-labelledby="dr-title">
        <div className="modal-dialog modal-lg modal-dialog-scrollable">
          <div className="modal-content">
            <div className="modal-header">
              <h5 className="modal-title" id="dr-title">Data Request #{id}</h5>
              <button type="button" className="btn-close" aria-label="Close" onClick={onClose} />
            </div>
            <div className="modal-body">
              {loading && !data ? <Loader /> : !data ? <ErrorBox message={error ?? "Unable to load the request."} /> : (
                <>
                  <dl className="row mb-3">
                    <dt className="col-sm-4">Type</dt><dd className="col-sm-8"><span className={`badge ${TYPE_BADGE[data.type]}`}>{data.type === "erasure" ? "Account deletion / erasure" : "Data correction"}</span></dd>
                    <dt className="col-sm-4">Account</dt>
                    <dd className="col-sm-8">
                      {data.name ?? "—"} <span className="text-muted">({data.regno ?? `ID ${data.user_id}`}, {data.account_type})</span>
                      {!data.account_active && <span className="badge text-bg-secondary ms-2">Inactive</span>}
                      <div><Link href={href(data.record_url)} className="small" target="_blank">Open the record <i className="bi bi-box-arrow-up-right" /></Link></div>
                    </dd>
                    <dt className="col-sm-4">Received</dt><dd className="col-sm-8">{formatDate(data.created_at, true)}{data.overdue && <span className="badge text-bg-danger ms-2">Overdue</span>}</dd>
                    <dt className="col-sm-4">Status</dt><dd className="col-sm-8"><span className={`badge ${STATUS_BADGE[data.status] ?? "text-bg-light"}`}>{label(data.status)}</span></dd>
                    {data.resolved_at && <><dt className="col-sm-4">Closed</dt><dd className="col-sm-8">{formatDate(data.resolved_at, true)}{data.resolved_by && ` by ${data.resolved_by}`}</dd></>}
                  </dl>

                  {data.fields.length > 0 && (
                    <table className="table table-sm table-bordered">
                      <thead><tr><th>Field</th><th>Current</th><th>Requested</th></tr></thead>
                      <tbody>{data.fields.map((f) => <tr key={f.field}><td>{f.label}</td><td>{f.current || "—"}</td><td className="fw-semibold">{f.requested}</td></tr>)}</tbody>
                    </table>
                  )}
                  {data.details && <div className="mb-3"><div className="small text-muted">User&apos;s note</div><div className="border rounded p-2 bg-light">{data.details}</div></div>}
                  {data.resolution && <div className="mb-3"><div className="small text-muted">Outcome</div><div className="border rounded p-2">{data.resolution}</div></div>}

                  {open && canEdit && (
                    <div className="border-top pt-3">
                      {data.type === "correction" ? (
                        <div className="alert alert-info small"><i className="bi bi-info-circle me-2" />Make the correction on the record (link above), then mark the request completed.</div>
                      ) : (
                        <div className="alert alert-warning small"><i className="bi bi-exclamation-triangle me-2" />Completing this request erases the account. {data.retention_notice}</div>
                      )}
                      <label htmlFor="dr-resolution" className="form-label">Outcome / reason (shown to the user)</label>
                      <textarea id="dr-resolution" className={`form-control${errors.resolution ? " is-invalid" : ""}`} rows={3} maxLength={2000} value={resolution} onChange={(e) => setResolution(e.target.value)} />
                      {errors.resolution && <div className="invalid-feedback">{errors.resolution[0]}</div>}
                      {data.type === "erasure" && (
                        <div className="form-check mt-2">
                          <input className={`form-check-input${errors.confirm_erasure ? " is-invalid" : ""}`} type="checkbox" id="dr-confirm" checked={confirmErase} onChange={(e) => setConfirmErase(e.target.checked)} />
                          <label className="form-check-label" htmlFor="dr-confirm">I have verified this request and the account&apos;s personal data is to be erased.</label>
                          {errors.confirm_erasure && <div className="invalid-feedback d-block">{errors.confirm_erasure[0]}</div>}
                        </div>
                      )}
                    </div>
                  )}
                </>
              )}
            </div>
            <div className="modal-footer">
              {open && canEdit && (
                <>
                  {data.status === "pending" && <button type="button" className="btn btn-outline-info" disabled={busy} onClick={() => act("in_progress")}>Mark In Progress</button>}
                  <button type="button" className="btn btn-outline-danger" disabled={busy} onClick={() => act("rejected")}>Reject</button>
                  <button type="button" className={`btn ${data.type === "erasure" ? "btn-danger" : "btn-success"}`} disabled={busy} onClick={() => act("completed")}>
                    {busy && <span className="spinner-border spinner-border-sm me-2" aria-hidden="true" />}
                    {data.type === "erasure" ? "Complete & Erase Account" : "Mark Completed"}
                  </button>
                </>
              )}
              <button type="button" className="btn btn-secondary" onClick={onClose}>Close</button>
            </div>
          </div>
        </div>
      </div>
      <div className="modal-backdrop show" />
    </>
  );
}
