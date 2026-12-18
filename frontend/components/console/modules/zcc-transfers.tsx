"use client";

// Transfer of Profile: the case of an Artist, Artist Group or Organisation moves from one
// Zonal Cultural Centre / SNA / NSD / CCRT / Kalakshetra Foundation to another ("ZCC" in the
// names below means any of them).
//   ZccTransferPanel  Artist Registration Preview (bottom): request a transfer, or
//                     accept / reject / withdraw the pending one.
//   ZccTransferList   /admin/zcc-transfers: incoming and outgoing requests of the own ZCC
//                     (Admin: every request, view only).
// The artist stays with the current ZCC until the receiving ZCC accepts.
// Backend: Console\ZccTransferController, App\Services\ZccTransferService.
import Link from "next/link";
import { useState } from "react";
import { http } from "@/lib/api/http";
import { useApiData } from "../crud/useApi";
import { dash, formatDate } from "../crud/common";
import { Pagination } from "../ui/DataTable";
import PageHeader, { ErrorBox, Loader } from "../ui/PageHeader";
import { confirmAction, failure, promptText, success } from "../ui/alerts";
import FormDialog from "../ui/FormDialog";
import { CONSOLE_BASE } from "@/lib/console-base";

export type TransferStatus = "pending" | "accepted" | "rejected" | "cancelled";

export type ZccTransfer = {
  id: number;
  artist_id: number;
  status: TransferStatus;
  from_zcc: string | null;
  to_zcc: string | null;
  reason: string;
  requested_by: string | null;
  requested_at: string | null;
  decided_by: string | null;
  decided_at: string | null;
  decision_remarks: string | null;
  direction: "incoming" | "outgoing" | null;
  can_decide: boolean;
  can_cancel: boolean;
};

export type TransferTarget = { id: number; code: string; name: string; kind?: "zcc" | "institution" };

const STATUS: Record<TransferStatus, [string, string]> = {
  pending: ["Pending", "bg-warning text-dark"],
  accepted: ["Accepted", "bg-success"],
  rejected: ["Rejected", "bg-danger"],
  cancelled: ["Withdrawn", "bg-secondary"],
};

export function TransferBadge({ status }: { status: TransferStatus }) {
  const [label, cls] = STATUS[status];
  return <span className={`badge ${cls}`}>{label}</span>;
}

/** Accept / reject / withdraw a pending request. Returns true when something changed. */
async function act(t: ZccTransfer, action: "accept" | "reject" | "cancel"): Promise<boolean> {
  let remarks: string | null = null;
  if (action === "accept") {
    if (!(await confirmAction("Accept this transfer?", `${dash(t.from_zcc)} will no longer manage this artist. Your organisation will review and manage the profile from now on.`, "Yes, accept"))) return false;
    remarks = await promptText("Acceptance remarks", "Optional remarks for the sending organisation", false);
    if (remarks === null) return false;
  } else if (action === "reject") {
    remarks = await promptText("Reject this transfer?", "Reason (sent to the requesting organisation). The artist stays with them.", true);
    if (remarks === null) return false;
  } else if (!(await confirmAction("Withdraw this request?", "The transfer request will be cancelled. The artist stays with your organisation.", "Yes, withdraw", "warning"))) {
    return false;
  }
  try {
    const res = await http.post(`/zcc-transfers/${t.id}/${action}`, action === "cancel" ? {} : { remarks: remarks || null });
    await success(res.message, action === "accept" ? "Accepted!" : action === "reject" ? "Rejected!" : "Withdrawn!", action === "accept" ? "success" : "alert");
    return true;
  } catch (e) {
    await failure(e);
    return false;
  }
}

function Actions({ t, onChanged, size = "" }: { t: ZccTransfer; onChanged: () => void; size?: string }) {
  const [busy, setBusy] = useState(false);
  const run = async (a: "accept" | "reject" | "cancel") => {
    setBusy(true);
    try {
      if (await act(t, a)) onChanged();
    } finally {
      setBusy(false);
    }
  };
  if (!t.can_decide && !t.can_cancel) return null;
  return (
    <div className="d-flex flex-wrap gap-2">
      {t.can_decide && (
        <>
          <button type="button" className={`btn btn-success ${size}`} disabled={busy} onClick={() => run("accept")}>
            <i className="bi bi-check-lg me-1" aria-hidden="true" />Accept
          </button>
          <button type="button" className={`btn btn-outline-danger ${size}`} disabled={busy} onClick={() => run("reject")}>
            <i className="bi bi-x-lg me-1" aria-hidden="true" />Reject
          </button>
        </>
      )}
      {t.can_cancel && (
        <button type="button" className={`btn btn-outline-secondary ${size}`} disabled={busy} onClick={() => run("cancel")}>
          <i className="bi bi-arrow-counterclockwise me-1" aria-hidden="true" />Withdraw
        </button>
      )}
    </div>
  );
}

// ---- Artist preview side panel --------------------------------------------------

/** No transfer pending and there is an organisation to transfer to. */
export const canRequestTransfer = (pending: ZccTransfer | null | undefined, targets: TransferTarget[] | undefined) => !pending && (targets?.length ?? 0) > 0;

/** Pending request and past requests; a new request opens ZccTransferDialog from the preview's action bar. */
export function ZccTransferPanel({ pending, history, onChanged }: {
  pending: ZccTransfer | null | undefined;
  history: ZccTransfer[] | undefined;
  onChanged: () => void;
}) {
  const past = history ?? [];
  if (!pending && !past.length) return null;

  return (
    <div className="pv-verify">
      <h2><i className="bi bi-arrow-left-right me-1" aria-hidden="true" />Transfer of Profile</h2>

      {pending && (
        <div className="small">
          <div className="mb-1"><TransferBadge status="pending" /> {pending.direction === "incoming" ? "Your organisation is asked to take over this artist." : "Waiting for the receiving organisation."}</div>
          <div><b>{dash(pending.from_zcc)}</b> <i className="bi bi-arrow-right" aria-hidden="true" /> <b>{dash(pending.to_zcc)}</b></div>
          <div className="mt-1" style={{ whiteSpace: "pre-line" }}>Reason: {pending.reason}</div>
          <div className="text-muted">By {dash(pending.requested_by)}, {formatDate(pending.requested_at, true)}</div>
          <div className="mt-2"><Actions t={pending} onChanged={onChanged} size="btn-sm" /></div>
        </div>
      )}

      {past.length > 0 && (
        <details className="small mt-2">
          <summary>Previous requests ({past.length})</summary>
          {past.map((t) => (
            <div key={t.id} className="pv-verify-row">
              <span><TransferBadge status={t.status} /> {formatDate(t.decided_at ?? t.requested_at)}</span>
              <span>{dash(t.from_zcc)} → {dash(t.to_zcc)}</span>
              {t.decision_remarks && <small className="text-muted">{t.decision_remarks}</small>}
            </div>
          ))}
        </details>
      )}
    </div>
  );
}

/** "Transfer Profile" popup: ask another ZCC or institution to take over the artist. */
export function ZccTransferDialog({ artistId, targets, onClose, onSent }: {
  artistId: number;
  targets: TransferTarget[];
  onClose: () => void;
  onSent: () => void;
}) {
  const [to, setTo] = useState("");
  const [reason, setReason] = useState("");
  const [errors, setErrors] = useState<{ to?: string; reason?: string }>({});
  const [busy, setBusy] = useState(false);

  async function submit(e: React.FormEvent) {
    e.preventDefault();
    const errs: typeof errors = {};
    if (!to) errs.to = "Select the organisation to transfer to.";
    if (reason.trim().length < 5) errs.reason = "Enter the reason for the transfer (at least 5 characters).";
    setErrors(errs);
    if (Object.keys(errs).length) return;
    const name = targets?.find((z) => String(z.id) === to)?.name ?? "The selected organisation";
    if (!(await confirmAction("Send transfer request?", `${name} will be asked to take over this artist. The artist stays with your organisation until they accept.`, "Yes, send"))) return;
    setBusy(true);
    try {
      const res = await http.post(`/artists/${artistId}/zcc-transfer`, { to_zcc_id: Number(to), reason: reason.trim() });
      await success(res.message, "Request sent!", "pending");
      onSent();
    } catch (err) {
      await failure(err);
    } finally {
      setBusy(false);
    }
  }

  return (
    <FormDialog title="Transfer of Profile" icon="bi-arrow-left-right" onClose={onClose}>
      <form onSubmit={submit} noValidate>
        <label className="form-label fw-bold mb-1" htmlFor="zt-to">Transfer to <span className="text-danger">*</span></label>
        <select id="zt-to" className={`form-select${errors.to ? " is-invalid" : ""}`} value={to} onChange={(e) => setTo(e.target.value)}>
          <option value="">Select ZCC or institution</option>
          {([["Zonal Cultural Centres", targets.filter((z) => z.kind !== "institution")], ["Institutions", targets.filter((z) => z.kind === "institution")]] as const).map(([label, list]) => list.length > 0 && (
            <optgroup key={label} label={label}>
              {list.map((z) => <option key={z.id} value={z.id}>{z.name} ({z.code})</option>)}
            </optgroup>
          ))}
        </select>
        {errors.to && <div className="invalid-feedback d-block">{errors.to}</div>}
        <label className="form-label fw-bold mb-1 mt-3" htmlFor="zt-reason">Reason <span className="text-danger">*</span></label>
        <textarea id="zt-reason" className={`form-control${errors.reason ? " is-invalid" : ""}`} rows={4} maxLength={1000}
          placeholder="e.g. The art form is reviewed by this institution, or the artist now lives in another zone" value={reason} onChange={(e) => setReason(e.target.value)} />
        {errors.reason && <div className="invalid-feedback d-block">{errors.reason}</div>}
        <div className="text-muted small mt-1">The artist stays with your organisation until the receiving organisation accepts.</div>
        <div className="d-flex justify-content-end gap-2 mt-3">
          <button type="button" className="btn btn-outline-secondary" disabled={busy} onClick={onClose}>Cancel</button>
          <button type="submit" className="btn btn-primary" disabled={busy}><i className="bi bi-send me-1" aria-hidden="true" />Send Request</button>
        </div>
      </form>
    </FormDialog>
  );
}

// ---- /admin/zcc-transfers ----------------------------------------------------------

type ListItem = ZccTransfer & {
  artist_name: string | null;
  regno: string | null;
  email: string | null;
  type_label: string;
  state_name: string | null;
};

type ListData = {
  items: ListItem[];
  counts: Record<TransferStatus, number>;
  is_zcc: boolean;
  meta: { current_page: number; last_page: number; total: number; from: number | null; to: number | null };
};

/**
 * May the viewer still open the artist? Admin: always. ZCC: while pending (the receiving
 * ZCC read-only), and afterwards only the ZCC that manages the artist now.
 */
function canOpen(t: ZccTransfer): boolean {
  if (t.direction === null || t.status === "pending") return true;
  return t.direction === "incoming" ? t.status === "accepted" : t.status !== "accepted";
}

const STATUS_TABS:[TransferStatus | "all", string][] = [["pending", "Pending"], ["accepted", "Accepted"], ["rejected", "Rejected"], ["cancelled", "Withdrawn"], ["all", "All"]];

export function ZccTransferList() {
  const [direction, setDirection] = useState<"incoming" | "outgoing">("incoming");
  const [status, setStatus] = useState<TransferStatus | "all">("pending");
  const [search, setSearch] = useState("");
  const [applied, setApplied] = useState("");
  const [page, setPage] = useState(1);
  const qs = new URLSearchParams({ direction, status, page: String(page), ...(applied ? { search: applied } : {}) });
  const { data, error, loading, reload } = useApiData<ListData>(`/zcc-transfers?${qs}`);
  const total = data ? Object.values(data.counts).reduce((a, b) => a + b, 0) : 0;

  return (
    <div className="container-fluid">
      <PageHeader title="Transfer of Profile" />
      <p className="text-muted small">
        A Zonal Cultural Centre, SNA, NSD, CCRT or Kalakshetra Foundation can transfer the case of an Artist, Artist Group or Organisation to
        any other of them, from the artist&apos;s preview (Registered Artist &gt; Preview &gt; Transfer Profile). The artist stays with the current
        organisation until the receiving organisation accepts the request.
      </p>

      <div className="d-flex flex-wrap justify-content-between align-items-center gap-2 mb-3">
        {data?.is_zcc !== false && (
          <div className="ar-status-tabs" role="tablist" aria-label="Direction">
            {([["incoming", "Received", "bi-box-arrow-in-down"], ["outgoing", "Sent", "bi-box-arrow-up"]] as const).map(([key, label, icon]) => (
              <button key={key} type="button" role="tab" aria-selected={direction === key} className={direction === key ? "active" : ""}
                onClick={() => { setDirection(key); setPage(1); }}>
                <i className={`bi ${icon}`} aria-hidden="true" /> {label}
              </button>
            ))}
          </div>
        )}
        <div className="ar-status-tabs" role="tablist" aria-label="Request status">
          {STATUS_TABS.map(([key, label]) => (
            <button key={key} type="button" role="tab" aria-selected={status === key} className={status === key ? "active" : ""}
              onClick={() => { setStatus(key); setPage(1); }}>
              {label}
              <span className="ar-count">{key === "all" ? total : data?.counts[key] ?? 0}</span>
            </button>
          ))}
        </div>
      </div>

      <form className="d-flex flex-wrap gap-2 mb-3" onSubmit={(e) => { e.preventDefault(); setApplied(search.trim()); setPage(1); }}>
        <input className="form-control" style={{ maxWidth: 340 }} type="search" maxLength={100} placeholder="Registration no., name or email"
          aria-label="Search" value={search} onChange={(e) => setSearch(e.target.value)} />
        <button type="submit" className="theme-btn rounded-2 d-inline-flex align-items-center py-2 px-4">Search</button>
        <button type="button" className="border-btn rounded-2 py-2 px-3" onClick={() => { setSearch(""); setApplied(""); setPage(1); }}>Reset</button>
      </form>

      <ErrorBox message={error} />
      {loading && !data ? (
        <Loader />
      ) : (
        <>
          <div className="table-responsive">
            <table className="table table-bordered table-data align-middle">
              <thead>
                <tr>
                  <th style={{ width: "5%" }}>S.No.</th>
                  <th>Artist</th>
                  <th>From → To</th>
                  <th>Reason</th>
                  <th>Requested</th>
                  <th>Status</th>
                  <th style={{ width: "12%" }}>Action</th>
                </tr>
              </thead>
              <tbody>
                {!data?.items.length ? (
                  <tr><td colSpan={7} className="text-center py-4">No transfer requests found.</td></tr>
                ) : (
                  data.items.map((t, i) => (
                    <tr key={t.id}>
                      <td>{(data.meta.from ?? 1) + i}</td>
                      <td className="oh-wrap">
                        <b>{dash(t.artist_name)}</b>
                        <small className="d-block text-muted">{dash(t.regno)} · {t.type_label}{t.state_name ? ` · ${t.state_name}` : ""}</small>
                      </td>
                      <td className="oh-wrap small">{dash(t.from_zcc)} <i className="bi bi-arrow-right" aria-hidden="true" /> {dash(t.to_zcc)}</td>
                      <td className="oh-wrap small" style={{ whiteSpace: "pre-line" }}>{t.reason}</td>
                      <td className="small">{formatDate(t.requested_at, true)}<small className="d-block text-muted">{dash(t.requested_by)}</small></td>
                      <td className="small">
                        <TransferBadge status={t.status} />
                        {t.decided_at && <small className="d-block text-muted">{formatDate(t.decided_at, true)}{t.decided_by ? `, ${t.decided_by}` : ""}</small>}
                        {t.decision_remarks && <small className="d-block">{t.decision_remarks}</small>}
                      </td>
                      <td>
                        <div className="d-flex flex-column gap-2 align-items-start">
                          {canOpen(t) && (
                            <Link href={`${CONSOLE_BASE}/artist/preview?id=${t.artist_id}`} className="btn btn-sm btn-outline-info" title="View artist profile">
                              <i className="bi bi-eye me-1" aria-hidden="true" />View
                            </Link>
                          )}
                          <Actions t={t} onChanged={reload} size="btn-sm" />
                        </div>
                      </td>
                    </tr>
                  ))
                )}
              </tbody>
            </table>
          </div>
          {data && (
            <div className="d-flex flex-wrap justify-content-between align-items-center gap-2 mt-2">
              <small className="text-muted">Showing {data.meta.from ?? 0}–{data.meta.to ?? 0} of {data.meta.total}</small>
              <Pagination current={data.meta.current_page} pages={data.meta.last_page} onPage={setPage} />
            </div>
          )}
        </>
      )}
    </div>
  );
}
