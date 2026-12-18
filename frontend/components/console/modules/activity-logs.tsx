"use client";

// Audit Trail -> Activity Log (DPDP accountability). Read-only, server-side paginated.
// Who changed what, who opened which personal-data record / KYC document, account erasures.
// The log never holds personal data values: only field names, record ids, IP.
import { Fragment, useState } from "react";
import { useApiData } from "../crud/useApi";
import { dash, formatDate } from "../crud/common";
import { Pagination } from "../ui/DataTable";
import PageHeader, { ErrorBox, Loader } from "../ui/PageHeader";

type Entry = {
  id: number; created_at: string; event: string; area: string | null; subject_id: number | null; description: string;
  properties: { fields?: string[]; status?: number; client?: string; [k: string]: unknown } | null;
  method: string | null; route: string | null; ip_address: string | null; user_agent: string | null;
  actor_id: number | null; actor: string | null; actor_email: string | null; role: string | null;
};
type Data = {
  items: Entry[];
  meta: { current_page: number; last_page: number; per_page: number; total: number };
  filters: { events: string[]; areas: string[] };
};
type Filters = { search: string; event: string; area: string; actor: string; subject_id: string; from: string; to: string };

const EMPTY: Filters = { search: "", event: "", area: "", actor: "", subject_id: "", from: "", to: "" };

const EVENT_LABEL: Record<string, [string, string]> = {
  created: ["Created", "bg-success"],
  updated: ["Updated", "bg-primary"],
  deleted: ["Deleted", "bg-danger"],
  viewed: ["Viewed", "bg-secondary"],
  kyc_opened: ["KYC opened", "bg-warning text-dark"],
  erased: ["Erased", "bg-dark"],
};

const label = (s: string) => s.replace(/[-_/]/g, " ").replace(/\b\w/g, (c) => c.toUpperCase());

export default function ActivityLogsPage() {
  const [page, setPage] = useState(1);
  const [form, setForm] = useState<Filters>(EMPTY);
  const [applied, setApplied] = useState<Filters>(EMPTY);
  const [open, setOpen] = useState<number | null>(null);

  const qs = new URLSearchParams({ page: String(page), per_page: "25" });
  (Object.keys(applied) as (keyof Filters)[]).forEach((k) => applied[k] && qs.set(k, applied[k]));
  const { data, error, loading } = useApiData<Data>(`/activity-logs?${qs.toString()}`);
  const from = data ? (data.meta.current_page - 1) * data.meta.per_page : 0;

  const set = (k: keyof Filters) => (e: React.ChangeEvent<HTMLInputElement | HTMLSelectElement>) => setForm((f) => ({ ...f, [k]: e.target.value }));
  const apply = (f: Filters) => {
    setApplied({ ...f, search: f.search.trim(), actor: f.actor.trim(), subject_id: f.subject_id.trim() });
    setPage(1);
    setOpen(null);
  };

  return (
    <div className="container-fluid">
      <PageHeader title="Activity Log" />
      <p className="text-muted small mb-3">
        <i className="bi bi-shield-lock me-1" aria-hidden="true" />
        Every change made after sign-in, every opening of a record holding personal data or a KYC document, and every account erasure.
        Entries cannot be edited and are kept for at least one year. Personal data values are never recorded, only field names.
      </p>
      <ErrorBox message={error} />

      <form
        className="row g-2 align-items-end mb-3"
        onSubmit={(e) => {
          e.preventDefault();
          apply(form);
        }}
      >
        <div className="col-6 col-md-2">
          <label className="form-label small mb-1" htmlFor="al-event">Action</label>
          <select id="al-event" className="form-select" value={form.event} onChange={set("event")}>
            <option value="">All</option>
            {(data?.filters.events ?? Object.keys(EVENT_LABEL)).map((ev) => (
              <option key={ev} value={ev}>{EVENT_LABEL[ev]?.[0] ?? label(ev)}</option>
            ))}
          </select>
        </div>
        <div className="col-6 col-md-2">
          <label className="form-label small mb-1" htmlFor="al-area">Area</label>
          <select id="al-area" className="form-select" value={form.area} onChange={set("area")}>
            <option value="">All</option>
            {(data?.filters.areas ?? []).map((a) => (
              <option key={a} value={a}>{label(a)}</option>
            ))}
          </select>
        </div>
        <div className="col-6 col-md-2">
          <label className="form-label small mb-1" htmlFor="al-actor">Done by</label>
          <input id="al-actor" className="form-control" placeholder="User ID or exact email" value={form.actor} onChange={set("actor")} />
        </div>
        <div className="col-6 col-md-1">
          <label className="form-label small mb-1" htmlFor="al-subject">Record ID</label>
          <input id="al-subject" className="form-control" inputMode="numeric" value={form.subject_id} onChange={set("subject_id")} />
        </div>
        <div className="col-6 col-md-2">
          <label className="form-label small mb-1" htmlFor="al-from">From</label>
          <input id="al-from" type="date" className="form-control" value={form.from} onChange={set("from")} />
        </div>
        <div className="col-6 col-md-2">
          <label className="form-label small mb-1" htmlFor="al-to">To</label>
          <input id="al-to" type="date" className="form-control" value={form.to} min={form.from || undefined} onChange={set("to")} />
        </div>
        <div className="col-12 col-md-1 d-flex gap-2">
          <button type="submit" className="theme-btn rounded-2 d-inline-flex align-items-center">Filter</button>
        </div>
        <div className="col-12 col-md-6">
          <input type="search" className="form-control" placeholder="Search description, name or IP" value={form.search} onChange={set("search")} aria-label="Search activity log" />
        </div>
        <div className="col-12 col-md-6 text-md-end">
          <button
            type="button"
            className="btn btn-outline-secondary btn-sm"
            onClick={() => {
              setForm(EMPTY);
              apply(EMPTY);
            }}
          >
            Clear filters
          </button>
        </div>
      </form>

      {loading && !data ? (
        <Loader />
      ) : (
        <>
          <div className="table-responsive">
            <table className="table table-bordered table-data align-middle">
              <thead>
                <tr>
                  <th>S.No</th><th>Date &amp; Time</th><th>Done by</th><th>Action</th><th>Description</th><th>IP Address</th><th />
                </tr>
              </thead>
              <tbody>
                {!data?.items.length ? (
                  <tr><td colSpan={7} className="dt-empty">No activity found.</td></tr>
                ) : (
                  data.items.map((l, i) => {
                    const [text, cls] = EVENT_LABEL[l.event] ?? [label(l.event), "bg-light text-dark"];
                    const fields = l.properties?.fields ?? [];
                    return (
                      <Fragment key={l.id}>
                        <tr>
                          <td>{from + i + 1}</td>
                          <td className="text-nowrap">{formatDate(l.created_at, true)}</td>
                          <td>
                            {dash(l.actor)}
                            {l.actor_id ? <small className="text-muted"> (#{l.actor_id})</small> : null}
                            <br />
                            <small className="text-muted">{[l.role, l.actor_email].filter(Boolean).join(" · ") || "—"}</small>
                          </td>
                          <td><span className={`badge ${cls}`}>{text}</span></td>
                          <td>
                            {l.description}
                            {fields.length > 0 && (
                              <div className="small text-muted text-truncate" style={{ maxWidth: 420 }} title={fields.join(", ")}>
                                Fields: {fields.join(", ")}
                              </div>
                            )}
                          </td>
                          <td>{dash(l.ip_address)}</td>
                          <td className="text-center">
                            <button
                              type="button"
                              className="btn btn-sm btn-outline-secondary"
                              aria-expanded={open === l.id}
                              aria-label={open === l.id ? "Hide details" : "Show details"}
                              onClick={() => setOpen(open === l.id ? null : l.id)}
                            >
                              <i className={`bi ${open === l.id ? "bi-chevron-up" : "bi-chevron-down"}`} aria-hidden="true" />
                            </button>
                          </td>
                        </tr>
                        {open === l.id && (
                          <tr className="table-light">
                            <td colSpan={7}>
                              <dl className="row small mb-0">
                                <dt className="col-sm-2">Request</dt>
                                <dd className="col-sm-10 font-monospace">{[l.method, l.route].filter(Boolean).join(" ") || "—"}</dd>
                                <dt className="col-sm-2">Area / Record</dt>
                                <dd className="col-sm-10">{l.area ? label(l.area) : "—"}{l.subject_id ? ` #${l.subject_id}` : ""}</dd>
                                <dt className="col-sm-2">Device</dt>
                                <dd className="col-sm-10 text-break">{dash(l.user_agent)}</dd>
                                <dt className="col-sm-2">Details</dt>
                                <dd className="col-sm-10 font-monospace text-break mb-0">{l.properties ? JSON.stringify(l.properties) : "—"}</dd>
                              </dl>
                            </td>
                          </tr>
                        )}
                      </Fragment>
                    );
                  })
                )}
              </tbody>
            </table>
          </div>
          {data && (
            <div className="dt-footer">
              <div className="dt-info">Showing {data.items.length ? from + 1 : 0} to {from + data.items.length} of {data.meta.total} entries</div>
              <Pagination current={data.meta.current_page} pages={data.meta.last_page} onPage={setPage} />
            </div>
          )}
        </>
      )}
    </div>
  );
}
