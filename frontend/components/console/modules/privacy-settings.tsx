"use client";

// Privacy & Data Settings (module /privacy-settings, every role): the data
// principal's rights under the DPDP Act 2023 / DPDP Rules 2025.
//  - give / withdraw the optional public artist directory consent (artists)
//  - request correction of locked fields (Name, Email, Mobile, State / District)
//  - request account deletion / erasure (with the statutory retention notice)
//  - consent history (append-only audit log)
// Backend: App\Http\Controllers\Api\V1\PrivacyController. Bootstrap 5 only.
import { useState } from "react";
import { http } from "@/lib/api/http";
import { ApiError } from "@/lib/api/client";
import { useApiData } from "../crud/useApi";
import { formatDate } from "../crud/common";
import { ErrorBox, Loader } from "../ui/PageHeader";
import FormCard from "../ui/FormCard";
import { confirmAction, failure, success } from "../ui/alerts";

type Field = { field: string; label: string; current: string };
type RequestRow = {
  id: number; type: "correction" | "erasure"; status: string; details: string | null; resolution: string | null;
  fields: { field: string; label: string; current: string; requested: string }[];
  created_at: string; resolved_at: string | null;
};
type PrivacyData = {
  notice_version: string;
  directory: { applicable: boolean; enabled: boolean; has_profile: boolean; verified: boolean };
  consents: { terms_accepted_at: string | null; privacy_accepted_at: string | null; policy_version: string | null; current: Record<string, boolean> };
  history: { purpose: string; label: string; granted: boolean; notice_version: string; source: string | null; at: string }[];
  correctable: Field[];
  requests: RequestRow[];
  retention_notice: string;
};

type Tab = "directory" | "correction" | "erasure" | "history";

const STATUS_BADGE: Record<string, string> = {
  pending: "text-bg-warning", in_progress: "text-bg-info", completed: "text-bg-success", rejected: "text-bg-danger", withdrawn: "text-bg-secondary",
};
const SOURCE_LABEL: Record<string, string> = {
  registration: "Registration", profile_update: "Profile", privacy_settings: "Privacy & Data Settings", admin: "Administrator",
};

export function PrivacySettingsPage() {
  const { data, error, loading, setData } = useApiData<PrivacyData>("/privacy");
  const [tab, setTab] = useState<Tab>("directory");

  if (loading && !data) return <Loader />;
  if (!data) return <ErrorBox message={error ?? "Unable to load your privacy settings."} />;

  const tabs: { id: Tab; label: string; icon: string }[] = [
    { id: "directory", label: data.directory.applicable ? "Directory Visibility" : "Your Consents", icon: "bi-eye" },
    { id: "correction", label: "Correct My Data", icon: "bi-pencil-square" },
    { id: "erasure", label: "Delete My Account", icon: "bi-trash3" },
    { id: "history", label: "Consent History", icon: "bi-clock-history" },
  ];

  return (
    <div className="container-fluid">
      <FormCard title="Privacy & Data Settings" icon="bi-shield-lock">
        <p className="text-muted mb-3">
          Manage how your personal data is used, as provided under the Digital Personal Data Protection Act, 2023. Read the{" "}
          <a href="/content/privacy-policy" target="_blank" rel="noopener noreferrer">Privacy Policy</a> (notice version {data.notice_version}).
        </p>

        <ul className="nav nav-tabs mb-4" role="tablist">
          {tabs.map((t) => (
            <li className="nav-item" role="presentation" key={t.id}>
              <button type="button" role="tab" aria-selected={tab === t.id} className={`nav-link${tab === t.id ? " active" : ""}`} onClick={() => setTab(t.id)}>
                <i className={`bi ${t.icon} me-2`} aria-hidden="true" />{t.label}
              </button>
            </li>
          ))}
        </ul>

        {tab === "directory" && <DirectoryTab data={data} onChange={setData} />}
        {tab === "correction" && <CorrectionTab data={data} onChange={setData} />}
        {tab === "erasure" && <ErasureTab data={data} onChange={setData} />}
        {tab === "history" && <HistoryTab data={data} />}
      </FormCard>
    </div>
  );
}

// ---------------------------------------------------------------- directory + consents

function DirectoryTab({ data, onChange }: { data: PrivacyData; onChange: (d: PrivacyData) => void }) {
  const [busy, setBusy] = useState(false);
  const d = data.directory;

  async function toggle(enabled: boolean) {
    if (!enabled && !(await confirmAction("Remove from the public directory?", "Your profile will no longer be shown on the public artist directory. You can turn this on again anytime.", "Yes, remove"))) return;
    setBusy(true);
    try {
      const res = await http.post<PrivacyData>("/privacy/directory", { enabled });
      onChange(res.data);
      await success(res.message, "Saved");
    } catch (e) {
      await failure(e);
    } finally {
      setBusy(false);
    }
  }

  return (
    <div className="row g-4">
      {d.applicable && (
        <div className="col-12">
          <div className="card">
            <div className="card-body">
              <h5 className="card-title"><i className="bi bi-people me-2" aria-hidden="true" />Public Artist Directory <span className="badge text-bg-light border ms-1">Optional</span></h5>
              <p className="card-text text-muted">
                When this is on, your verified profile (name, art form, location, photo and portfolio) is listed on the public website.
                Your contact details and identity documents are never shown publicly. Turning it off takes effect immediately.
              </p>
              <div className="form-check form-switch fs-5">
                <input className="form-check-input" type="checkbox" role="switch" id="directory-switch" checked={d.enabled} disabled={busy} onChange={(e) => toggle(e.target.checked)} />
                <label className="form-check-label fs-6" htmlFor="directory-switch">
                  {d.enabled ? "Shown in the public artist directory" : "Not shown in the public artist directory"}
                  {busy && <span className="spinner-border spinner-border-sm ms-2" aria-hidden="true" />}
                </label>
              </div>
              {d.enabled && !d.verified && (
                <div className="alert alert-info mt-3 mb-0 py-2"><i className="bi bi-info-circle me-2" />Your profile will appear once your Zonal Cultural Centre verifies it.</div>
              )}
            </div>
          </div>
        </div>
      )}

      <div className="col-12">
        <div className="card">
          <div className="card-body">
            <h5 className="card-title"><i className="bi bi-check2-square me-2" aria-hidden="true" />Consents on Record</h5>
            <ul className="list-group list-group-flush">
              <li className="list-group-item d-flex justify-content-between px-0">
                <span>Terms &amp; Conditions</span>
                <span className="text-muted">{data.consents.terms_accepted_at ? `Accepted ${formatDate(data.consents.terms_accepted_at, true)}` : "—"}</span>
              </li>
              <li className="list-group-item d-flex justify-content-between px-0">
                <span>Privacy Policy (data processing)</span>
                <span className="text-muted">
                  {data.consents.privacy_accepted_at ? `Accepted ${formatDate(data.consents.privacy_accepted_at, true)}` : "—"}
                  {data.consents.policy_version && ` · v${data.consents.policy_version}`}
                </span>
              </li>
            </ul>
            <p className="small text-muted mt-3 mb-0">
              Consent to process your data for registration and verification is needed to keep your account. To withdraw it, request account deletion in the
              &ldquo;Delete My Account&rdquo; tab.
            </p>
          </div>
        </div>
      </div>
    </div>
  );
}

// ---------------------------------------------------------------- correction

function CorrectionTab({ data, onChange }: { data: PrivacyData; onChange: (d: PrivacyData) => void }) {
  const [picked, setPicked] = useState<Record<string, string>>({});
  const [details, setDetails] = useState("");
  const [errors, setErrors] = useState<Record<string, string[]>>({});
  const [busy, setBusy] = useState(false);
  const open = data.requests.some((r) => r.type === "correction" && ["pending", "in_progress"].includes(r.status));
  const selected = Object.keys(picked);

  async function submit(e: React.FormEvent) {
    e.preventDefault();
    const errs: Record<string, string[]> = {};
    if (!selected.length) errs.fields = ["Select at least one field to correct."];
    selected.forEach((f, i) => { if (!picked[f].trim()) errs[`fields.${i}.requested`] = ["Enter the correct value."]; });
    if (!details.trim()) errs.details = ["Explain the correction."];
    setErrors(errs);
    if (Object.keys(errs).length) return;

    setBusy(true);
    try {
      const res = await http.post<PrivacyData>("/privacy/requests", {
        type: "correction", details: details.trim(), fields: selected.map((field) => ({ field, requested: picked[field].trim() })),
      });
      onChange(res.data);
      setPicked({}); setDetails("");
      await success(res.message, "Request submitted");
    } catch (ex) {
      if (ex instanceof ApiError && Object.keys(ex.errors).length) setErrors(ex.errors);
      else await failure(ex);
    } finally {
      setBusy(false);
    }
  }

  return (
    <>
      <p className="text-muted">
        Some details cannot be changed by you once given (they are used to verify your identity and map you to your Zonal Cultural Centre).
        If one is wrong, ask for it to be corrected; the officer responsible for your account may contact you for proof.
      </p>
      {open ? (
        <div className="alert alert-warning"><i className="bi bi-hourglass-split me-2" />You already have an open correction request. You can send another once it is processed.</div>
      ) : (
        <form className="card" noValidate onSubmit={submit}>
          <div className="card-body">
            {errors.fields && <div className="alert alert-danger py-2">{errors.fields[0]}</div>}
            <div className="table-responsive">
              <table className="table align-middle mb-3">
                <thead><tr><th className="w-auto">Correct</th><th>Field</th><th>Current value</th><th>Correct value</th></tr></thead>
                <tbody>
                  {data.correctable.map((f) => {
                    const on = f.field in picked;
                    const i = selected.indexOf(f.field);
                    const err = errors[`fields.${i}.requested`]?.[0];
                    return (
                      <tr key={f.field}>
                        <td>
                          <input className="form-check-input" type="checkbox" id={`fix-${f.field}`} checked={on} aria-label={`Correct ${f.label}`}
                            onChange={(e) => setPicked((p) => { const n = { ...p }; if (e.target.checked) n[f.field] = ""; else delete n[f.field]; return n; })} />
                        </td>
                        <td><label htmlFor={`fix-${f.field}`} className="mb-0">{f.label}</label></td>
                        <td className="text-muted">{f.current || "—"}</td>
                        <td>
                          {on && (
                            <>
                              <input className={`form-control form-control-sm${err ? " is-invalid" : ""}`} maxLength={255} value={picked[f.field]} aria-label={`Correct ${f.label}`}
                                onChange={(e) => setPicked((p) => ({ ...p, [f.field]: e.target.value }))} />
                              {err && <div className="invalid-feedback">{err}</div>}
                            </>
                          )}
                        </td>
                      </tr>
                    );
                  })}
                </tbody>
              </table>
            </div>
            <label htmlFor="correction-details" className="form-label">Reason / details <span className="text-danger">*</span></label>
            <textarea id="correction-details" className={`form-control${errors.details ? " is-invalid" : ""}`} rows={3} maxLength={2000} value={details} onChange={(e) => setDetails(e.target.value)} />
            {errors.details && <div className="invalid-feedback">{errors.details[0]}</div>}
            <div className="text-end mt-3">
              <button type="submit" className="btn btn-primary" disabled={busy}>
                {busy ? <span className="spinner-border spinner-border-sm me-2" aria-hidden="true" /> : <i className="bi bi-send me-2" />}Submit Correction Request
              </button>
            </div>
          </div>
        </form>
      )}
      <RequestList rows={data.requests.filter((r) => r.type === "correction")} onChange={onChange} />
    </>
  );
}

// ---------------------------------------------------------------- erasure

function ErasureTab({ data, onChange }: { data: PrivacyData; onChange: (d: PrivacyData) => void }) {
  const [details, setDetails] = useState("");
  const [confirm, setConfirm] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);
  const open = data.requests.some((r) => r.type === "erasure" && ["pending", "in_progress"].includes(r.status));

  async function submit(e: React.FormEvent) {
    e.preventDefault();
    if (!confirm) { setError("Please confirm that you have read the retention notice."); return; }
    setError(null);
    if (!(await confirmAction("Request account deletion?", "Your account will be closed and your personal data erased once the request is approved. This cannot be undone.", "Yes, request deletion", "alert"))) return;
    setBusy(true);
    try {
      const res = await http.post<PrivacyData>("/privacy/requests", { type: "erasure", details: details.trim() || undefined, confirm: true });
      onChange(res.data);
      setDetails(""); setConfirm(false);
      await success(res.message, "Request submitted");
    } catch (ex) {
      await failure(ex);
    } finally {
      setBusy(false);
    }
  }

  return (
    <>
      <div className="alert alert-secondary">
        <h6 className="alert-heading"><i className="bi bi-archive me-2" />Statutory retention notice</h6>
        <p className="mb-0 small">{data.retention_notice}</p>
      </div>
      {open ? (
        <div className="alert alert-warning"><i className="bi bi-hourglass-split me-2" />Your deletion request is being processed. You can withdraw it below while it is still pending.</div>
      ) : (
        <form className="card border-danger-subtle" noValidate onSubmit={submit}>
          <div className="card-body">
            <label htmlFor="erasure-details" className="form-label">Reason (optional)</label>
            <textarea id="erasure-details" className="form-control" rows={3} maxLength={2000} value={details} onChange={(e) => setDetails(e.target.value)} />
            <div className="form-check mt-3">
              <input className={`form-check-input${error ? " is-invalid" : ""}`} type="checkbox" id="erasure-confirm" checked={confirm} onChange={(e) => setConfirm(e.target.checked)} />
              <label className="form-check-label" htmlFor="erasure-confirm">
                I have read the retention notice and want my account deleted and my personal data erased. <span className="text-danger">*</span>
              </label>
              {error && <div className="invalid-feedback d-block">{error}</div>}
            </div>
            <div className="text-end mt-3">
              <button type="submit" className="btn btn-danger" disabled={busy}>
                {busy ? <span className="spinner-border spinner-border-sm me-2" aria-hidden="true" /> : <i className="bi bi-trash3 me-2" />}Request Account Deletion
              </button>
            </div>
          </div>
        </form>
      )}
      <RequestList rows={data.requests.filter((r) => r.type === "erasure")} onChange={onChange} />
    </>
  );
}

function RequestList({ rows, onChange }: { rows: RequestRow[]; onChange: (d: PrivacyData) => void }) {
  if (!rows.length) return null;

  async function withdraw(id: number) {
    if (!(await confirmAction("Withdraw this request?", "The request will be closed without any change.", "Yes, withdraw"))) return;
    try {
      const res = await http.post<PrivacyData>(`/privacy/requests/${id}/withdraw`);
      onChange(res.data);
      await success(res.message, "Withdrawn");
    } catch (e) {
      await failure(e);
    }
  }

  return (
    <div className="mt-4">
      <h6 className="mb-2">Your requests</h6>
      <div className="table-responsive">
        <table className="table table-sm align-middle">
          <thead><tr><th>#</th><th>Submitted</th><th>Details</th><th>Status</th><th /></tr></thead>
          <tbody>
            {rows.map((r) => (
              <tr key={r.id}>
                <td>{r.id}</td>
                <td>{formatDate(r.created_at, true)}</td>
                <td className="small">
                  {r.fields.map((f) => <div key={f.field}>{f.label}: <s className="text-muted">{f.current || "—"}</s> → {f.requested}</div>)}
                  {r.details && <div className="text-muted">{r.details}</div>}
                  {r.resolution && <div className="mt-1"><b>Outcome:</b> {r.resolution}</div>}
                </td>
                <td><span className={`badge ${STATUS_BADGE[r.status] ?? "text-bg-light"}`}>{r.status.replace("_", " ")}</span></td>
                <td className="text-end">
                  {r.status === "pending" && <button type="button" className="btn btn-sm btn-outline-secondary" onClick={() => withdraw(r.id)}>Withdraw</button>}
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </div>
  );
}

// ---------------------------------------------------------------- history

function HistoryTab({ data }: { data: PrivacyData }) {
  if (!data.history.length) return <p className="text-muted">No consent events recorded yet.</p>;
  return (
    <div className="table-responsive">
      <table className="table table-sm align-middle">
        <thead><tr><th>Date</th><th>Purpose</th><th>Action</th><th>Where</th><th>Notice</th></tr></thead>
        <tbody>
          {data.history.map((h, i) => (
            <tr key={i}>
              <td className="text-nowrap">{formatDate(h.at, true)}</td>
              <td>{h.label}</td>
              <td><span className={`badge ${h.granted ? "text-bg-success" : "text-bg-secondary"}`}>{h.granted ? "Given" : "Withdrawn"}</span></td>
              <td>{SOURCE_LABEL[h.source ?? ""] ?? h.source ?? "—"}</td>
              <td>v{h.notice_version}</td>
            </tr>
          ))}
        </tbody>
      </table>
      <p className="small text-muted">This log cannot be edited and is kept for at least one year, as required for audit.</p>
    </div>
  );
}
