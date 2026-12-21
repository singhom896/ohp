"use client";

// Email & SMS Templates, module /message-templates (Super Admin): the texts of
// Opportunity_Hub_Email_and_SMS_Templates.pdf. Templates are fixed by code, so
// there is no create / delete: edit the text, switch on / off, restore the
// default, preview with sample values and send a test.
// Backend: App\Http\Controllers\Api\V1\Console\MessageTemplateController. Bootstrap 5 only.
import { useRef, useState } from "react";
import { useRouter, useSearchParams } from "next/navigation";
import { http } from "@/lib/api/http";
import { ApiError } from "@/lib/api/client";
import { useConsole } from "@/context/ConsoleContext";
import { useApiData } from "../crud/useApi";
import { formatDate } from "../crud/common";
import { ErrorBox, Loader } from "../ui/PageHeader";
import FormCard, { FormFooter, FormSection } from "../ui/FormCard";
import RichTextEditor from "../ui/RichTextEditor";
import SafeHtml from "../ui/SafeHtml";
import type { CkApi } from "../ui/CkEditorInner";
import StatusSwitch from "../ui/StatusSwitch";
import { confirmAction, failure, success } from "../ui/alerts";

type Channel = "email" | "sms";
type Row = {
  id: number; channel: Channel; code: string; sr_no: number | null; module: string; title: string; subject: string | null;
  receiver: string | null; active: boolean; locked: boolean; proposed: boolean; connected: boolean; customised: boolean;
  dlt_template_id: string | null; updated_at: string | null;
};
type Detail = Row & { body: string; placeholders: string[]; default_subject: string | null; default_body: string; samples: Record<string, string> };
type ListData = {
  items: Row[]; modules: string[]; counts: { email: number; sms: number; inactive: number };
  delivery: { email: boolean; sms: boolean; sms_driver: string };
};
type Preview = { subject?: string; html?: string; text?: string; length?: number; parts?: number };

const MODULE = "/message-templates";
const CHANNEL_BADGE: Record<Channel, string> = { email: "text-bg-primary", sms: "text-bg-success" };
const CHANNEL_LABEL: Record<Channel, string> = { email: "Email", sms: "SMS" };

/** SMS length and parts: 160 characters (or 70 in Hindi / Unicode) for one part. */
function smsInfo(text: string) {
  const unicode = /[^\x00-\x7F]/.test(text);
  const [single, multi] = unicode ? [70, 67] : [160, 153];
  const parts = text.length <= single ? 1 : Math.ceil(text.length / multi);
  return { length: text.length, parts, unicode };
}

export default function MessageTemplatesPage() {
  const params = useSearchParams();
  const router = useRouter();
  const { href } = useConsole();
  const id = params.get("id");
  const tab: Channel = params.get("tab") === "sms" ? "sms" : "email";
  const listUrl = (c: Channel) => `${href(MODULE)}${c === "sms" ? "?tab=sms" : ""}`;

  if (id) return <TemplateEditor id={Number(id)} backUrl={listUrl(tab)} onBack={() => router.push(listUrl(tab))} />;
  return (
    <TemplateList
      key={tab}
      channel={tab}
      onTab={(c) => router.push(listUrl(c))}
      onOpen={(t) => router.push(`${href(MODULE)}?tab=${tab}&id=${t}`)}
    />
  );
}

const TABS: { id: Channel; label: string; icon: string }[] = [
  { id: "email", label: "Email Templates", icon: "bi-envelope" },
  { id: "sms", label: "SMS Templates", icon: "bi-chat-left-text" },
];

function TemplateList({ channel, onTab, onOpen }: { channel: Channel; onTab: (c: Channel) => void; onOpen: (id: number) => void }) {
  const { can } = useConsole();
  const canEdit = can(MODULE, "edit");
  const isEmail = channel === "email";
  const [filters, setFilters] = useState({ module: "", status: "", search: "" });
  const [draft, setDraft] = useState(filters);
  const qs = new URLSearchParams({ channel, ...Object.fromEntries(Object.entries(filters).filter(([, v]) => v)) });
  const { data, error, loading, setData } = useApiData<ListData>(`${MODULE}?${qs}`);
  const off = data ? data.items.filter((r) => !r.active).length : 0;

  const setActive = (rowId: number, active: boolean) =>
    setData((d) => (d ? { ...d, items: d.items.map((r) => (r.id === rowId ? { ...r, active } : r)) } : d));

  return (
    <div className="container-fluid">
      <FormCard title="Email & SMS Templates" icon="bi-envelope-paper">
        <div className="pf-form pb-4">
          <p className="text-muted">
            Messages the portal sends by email and SMS. Edit the text, switch a message off, or send yourself a test.
            Words in square brackets, such as <code>[Recipient Name]</code>, are filled in when the message is sent.
          </p>

          <ul className="nav nav-tabs mb-3" role="tablist">
            {TABS.map((t) => (
              <li className="nav-item" role="presentation" key={t.id}>
                <button type="button" role="tab" aria-selected={channel === t.id} className={`nav-link fw-semibold${channel === t.id ? " active" : ""}`} onClick={() => onTab(t.id)}>
                  <i className={`bi ${t.icon} me-2`} aria-hidden="true" />{t.label}
                  {data && <span className={`badge ms-2 ${CHANNEL_BADGE[t.id]}`}>{data.counts[t.id]}</span>}
                </button>
              </li>
            ))}
          </ul>

          {data && isEmail && !data.delivery.email && (
            <div className="alert alert-warning py-2 small"><i className="bi bi-exclamation-triangle me-1" />Email is switched off on this server (EMAIL_ENABLED=false): no email is sent.</div>
          )}
          {data && !isEmail && (!data.delivery.sms || data.delivery.sms_driver === "log") && (
            <div className="alert alert-warning py-2 small">
              <i className="bi bi-exclamation-triangle me-1" />
              {!data.delivery.sms ? "SMS is switched off on this server (MOBILE_SMS_ENABLED=false): no SMS is sent." : "SMS_DRIVER=log: SMS are written to the server log, not sent to phones."}
            </div>
          )}

          <form className="row g-2 align-items-end mb-3" onSubmit={(e) => { e.preventDefault(); setFilters(draft); }}>
            <div className="col-md-3">
              <label className="form-label small" htmlFor="mt-module">Module</label>
              <select id="mt-module" className="form-select" value={draft.module} onChange={(e) => setDraft({ ...draft, module: e.target.value })}>
                <option value="">All</option>
                {(data?.modules ?? []).map((m) => <option key={m} value={m}>{m}</option>)}
              </select>
            </div>
            <div className="col-md-3">
              <label className="form-label small" htmlFor="mt-status">Status</label>
              <select id="mt-status" className="form-select" value={draft.status} onChange={(e) => setDraft({ ...draft, status: e.target.value })}>
                <option value="">All</option>
                <option value="active">On</option>
                <option value="inactive">Off</option>
                <option value="connected">In use</option>
                <option value="not_connected">Not connected yet</option>
              </select>
            </div>
            <div className="col-md-4">
              <label className="form-label small" htmlFor="mt-search">Search</label>
              <input id="mt-search" className="form-control" placeholder={isEmail ? "Subject or text" : "SMS type or text"} maxLength={100} value={draft.search} onChange={(e) => setDraft({ ...draft, search: e.target.value })} />
            </div>
            <div className="col-md-2 d-grid">
              <button type="submit" className="btn btn-primary"><i className="bi bi-search me-2" />Filter</button>
            </div>
          </form>

          {loading && !data ? <Loader /> : !data ? <ErrorBox message={error ?? "Unable to load the templates."} /> : (
            <>
              <div className="small text-muted mb-2">
                {data.items.length} {isEmail ? "email" : "SMS"} template{data.items.length === 1 ? "" : "s"}{off > 0 ? ` · ${off} switched off` : ""}
              </div>
              <div className="table-responsive">
                <table className="table table-hover align-middle">
                  <thead>
                    <tr>
                      <th>Sr.</th><th>Module</th><th>{isEmail ? "Email subject" : "SMS type"}</th>
                      {!isEmail && <th>DLT Template ID</th>}
                      <th>Usage</th><th className="text-center">On / Off</th><th />
                    </tr>
                  </thead>
                  <tbody>
                    {data.items.length === 0 && <tr><td colSpan={isEmail ? 6 : 7} className="text-center text-muted py-4">No templates found.</td></tr>}
                    {data.items.map((r) => (
                      <tr key={r.id}>
                        <td>{r.sr_no ?? "—"}</td>
                        <td className="small">{r.module}</td>
                        <td>
                          <div className="fw-semibold">{r.title}</div>
                          <small className="text-muted">To: {r.receiver ?? "—"}</small>
                          {r.customised && <span className="badge text-bg-info ms-2">Edited</span>}
                        </td>
                        {!isEmail && (
                          <td className="small">{r.dlt_template_id ? <code>{r.dlt_template_id}</code> : <span className="badge text-bg-light border">Not set</span>}</td>
                        )}
                        <td className="small">
                          {r.connected
                            ? <span className="badge text-bg-success">In use</span>
                            : <span className="badge text-bg-light border" title="The portal does not send this message yet. The text is ready for when it does.">Not connected yet</span>}
                          {r.proposed && <span className="badge text-bg-warning ms-1">Proposed</span>}
                        </td>
                        <td className="text-center">
                          {r.locked
                            ? <span className="badge text-bg-dark" title="Needed for sign-up and login; always on."><i className="bi bi-lock me-1" />Always on</span>
                            : <StatusSwitch checked={r.active} canEdit={canEdit} endpoint={`${MODULE}/${r.id}/status`} entity="template"
                                activeLabel="On" inactiveLabel="Off"
                                confirmText={(on) => (on ? "Switch this message on?" : "Switch this message off? It will not be sent until you switch it on again.")}
                                onChanged={(s) => setActive(r.id, !!s)} />}
                        </td>
                        <td className="text-end">
                          <button type="button" className="btn btn-sm btn-outline-primary text-nowrap" onClick={() => onOpen(r.id)}>
                            <i className={`bi ${canEdit ? "bi-pencil-square" : "bi-eye"} me-1`} />{canEdit ? "Edit" : "View"}
                          </button>
                        </td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            </>
          )}
        </div>
      </FormCard>
    </div>
  );
}

function TemplateEditor({ id, backUrl, onBack }: { id: number; backUrl: string; onBack: () => void }) {
  const { can } = useConsole();
  const canEdit = can(MODULE, "edit");
  const { data, error, loading, setData } = useApiData<Detail>(`${MODULE}/${id}`);
  const [form, setForm] = useState<{ subject: string; body: string; dlt_template_id: string; active: boolean } | null>(null);
  const [errors, setErrors] = useState<Record<string, string[]>>({});
  const [busy, setBusy] = useState(false);
  const [preview, setPreview] = useState<Preview | null>(null);
  const [testTo, setTestTo] = useState("");
  const bodyRef = useRef<HTMLTextAreaElement>(null);
  const ckApi = useRef<CkApi | null>(null);
  const subjectRef = useRef<HTMLInputElement>(null);
  const lastField = useRef<"subject" | "body">("body");

  if (loading && !data) return <Loader />;
  if (!data) return <ErrorBox message={error ?? "Unable to load the template."} />;

  const f = form ?? { subject: data.subject ?? "", body: data.body, dlt_template_id: data.dlt_template_id ?? "", active: data.active };
  const set = (patch: Partial<typeof f>) => setForm({ ...f, ...patch });
  const isEmail = data.channel === "email";
  const sms = smsInfo(f.body);
  const dirty = f.subject !== (data.subject ?? "") || f.body !== data.body || f.dlt_template_id !== (data.dlt_template_id ?? "") || f.active !== data.active;
  const payload = { subject: isEmail ? f.subject : undefined, body: f.body, dlt_template_id: isEmail ? undefined : f.dlt_template_id, active: f.active };

  /** Insert "[Name]" where the cursor was, in the subject or the message. */
  function insert(name: string) {
    const token = `[${name}]`;
    const useSubject = isEmail && lastField.current === "subject";
    if (isEmail && !useSubject) {
      ckApi.current?.insertText(token);
      return;
    }
    const el = useSubject ? subjectRef.current : bodyRef.current;
    const value = useSubject ? f.subject : f.body;
    const start = el?.selectionStart ?? value.length;
    const end = el?.selectionEnd ?? value.length;
    const next = value.slice(0, start) + token + value.slice(end);
    set(useSubject ? { subject: next } : { body: next });
    window.setTimeout(() => { el?.focus(); el?.setSelectionRange(start + token.length, start + token.length); }, 0);
  }

  async function run<T>(fn: () => Promise<T>): Promise<T | null> {
    setBusy(true);
    setErrors({});
    try {
      return await fn();
    } catch (e) {
      if (e instanceof ApiError && Object.keys(e.errors).length) setErrors(e.errors);
      await failure(e);
      return null;
    } finally {
      setBusy(false);
    }
  }

  async function save(e: React.FormEvent) {
    e.preventDefault();
    const res = await run(() => http.put<Detail>(`${MODULE}/${id}`, payload));
    if (res) {
      setData({ ...data!, ...res.data });
      setForm(null);
      await success(res.message);
    }
  }

  async function restore() {
    if (!(await confirmAction("Restore the default text?", "The approved text will replace the current subject and message.", "Yes, restore"))) return;
    const res = await run(() => http.post<Detail>(`${MODULE}/${id}/reset`));
    if (res) {
      setData({ ...data!, ...res.data });
      setForm(null);
      setPreview(null);
      await success(res.message, "Restored!");
    }
  }

  async function showPreview() {
    const res = await run(() => http.post<Preview>(`${MODULE}/${id}/preview`, payload));
    if (res) setPreview(res.data);
  }

  async function sendTest() {
    const res = await run(() => http.post(`${MODULE}/${id}/test`, { ...payload, to: testTo.trim() }));
    if (res) await success(res.message, "Sent!");
  }

  const err = (k: string) => errors[k]?.[0];

  return (
    <div className="container-fluid">
      <FormCard title={`${CHANNEL_LABEL[data.channel]} template: ${data.title}`} icon={isEmail ? "bi-envelope" : "bi-chat-left-text"} backHref={backUrl}>
        <form className="form-box pf-form" onSubmit={save}>
          <FormSection title="About this message" icon="bi-info-circle">
            <div className="row g-2 small">
              <div className="col-md-3"><span className="text-muted d-block">Sr. No.</span>{data.sr_no ?? "—"}</div>
              <div className="col-md-3"><span className="text-muted d-block">Module</span>{data.module}</div>
              <div className="col-md-3"><span className="text-muted d-block">Sent to</span>{data.receiver ?? "—"}</div>
              <div className="col-md-3">
                <span className="text-muted d-block">Usage</span>
                {data.connected ? <span className="badge text-bg-success">In use</span> : <span className="badge text-bg-light border">Not connected yet</span>}
                {data.proposed && <span className="badge text-bg-warning ms-1">Proposed</span>}
                {data.locked && <span className="badge text-bg-dark ms-1"><i className="bi bi-lock me-1" />Always on</span>}
              </div>
            </div>
            {!data.connected && (
              <p className="small text-muted mt-2 mb-0">The portal does not send this message yet. Your text is saved and used once the feature sends it.</p>
            )}
          </FormSection>

          <FormSection title="Message" icon="bi-pencil" extra={data.updated_at ? <small className="text-muted">Last saved {formatDate(data.updated_at, true)}</small> : null}>
            <div className="row g-3">
              {isEmail && (
                <div className="col-12">
                  <label className="form-label" htmlFor="mt-subject">Email subject <span className="text-danger">*</span></label>
                  <input id="mt-subject" ref={subjectRef} className={`form-control ${err("subject") ? "is-invalid" : ""}`} maxLength={255} disabled={!canEdit}
                    value={f.subject} onFocus={() => { lastField.current = "subject"; }} onChange={(e) => set({ subject: e.target.value })} />
                  {err("subject") && <div className="invalid-feedback">{err("subject")}</div>}
                </div>
              )}
              {isEmail ? (
                <div className="col-12" onFocus={() => { lastField.current = "body"; }}>
                  {canEdit ? (
                    <RichTextEditor name="mt-body" label="Email text" required toolbar="email" apiRef={ckApi}
                      value={f.body} onChange={(html) => set({ body: html })} error={err("body")}
                      help="Click in the text, then on a placeholder below to insert it there." />
                  ) : (
                    <>
                      <span className="form-label d-block">Email text</span>
                      <SafeHtml html={f.body} className="border rounded p-3 bg-white" />
                    </>
                  )}
                </div>
              ) : (
              <div className="col-12">
                <label className="form-label" htmlFor="mt-body">SMS text <span className="text-danger">*</span></label>
                <textarea id="mt-body" ref={bodyRef} className={`form-control ${err("body") ? "is-invalid" : ""}`} rows={4}
                  maxLength={1000} disabled={!canEdit} value={f.body}
                  onFocus={() => { lastField.current = "body"; }} onChange={(e) => set({ body: e.target.value })} />
                {err("body") && <div className="invalid-feedback">{err("body")}</div>}
                {!isEmail && (
                  <div className={`form-text ${sms.parts > 1 ? "text-warning" : ""}`}>
                    {sms.length} characters · {sms.parts} SMS part{sms.parts > 1 ? "s" : ""}{sms.unicode ? " (Hindi / Unicode: 70 characters per part)" : ""}.
                    Placeholders are counted as written; the sent message may be longer.
                  </div>
                )}
              </div>
              )}
              {canEdit && data.placeholders.length > 0 && (
                <div className="col-12">
                  <span className="form-label d-block small mb-1">Insert a placeholder (filled in when the message is sent):</span>
                  <div className="d-flex flex-wrap gap-1">
                    {data.placeholders.map((p) => (
                      <button key={p} type="button" className="btn btn-sm btn-outline-secondary" title={`Example: ${data.samples[p] ?? ""}`} onClick={() => insert(p)}>[{p}]</button>
                    ))}
                  </div>
                </div>
              )}
              {!isEmail && (
                <div className="col-md-6">
                  <label className="form-label" htmlFor="mt-dlt">DLT Template ID</label>
                  <input id="mt-dlt" className={`form-control ${err("dlt_template_id") ? "is-invalid" : ""}`} maxLength={50} disabled={!canEdit}
                    placeholder="e.g. 1107161234567890123" value={f.dlt_template_id} onChange={(e) => set({ dlt_template_id: e.target.value })} />
                  {err("dlt_template_id") && <div className="invalid-feedback">{err("dlt_template_id")}</div>}
                  <div className="form-text">Registered on the DLT portal (TRAI). The SMS text must match the registered text exactly.</div>
                </div>
              )}
              <div className="col-md-6 d-flex align-items-end">
                <div className="form-check form-switch">
                  <input id="mt-active" className="form-check-input" type="checkbox" role="switch" checked={f.active || data.locked}
                    disabled={!canEdit || data.locked} onChange={(e) => set({ active: e.target.checked })} />
                  <label className="form-check-label" htmlFor="mt-active">
                    {data.locked ? "Always on (needed for sign-up and login)" : f.active ? "On: this message is sent" : "Off: this message is not sent"}
                  </label>
                </div>
              </div>
            </div>
          </FormSection>

          <FormSection title="Preview and test" icon="bi-eye">
            <div className="row g-2 align-items-end">
              <div className="col-md-auto">
                <button type="button" className="btn btn-outline-primary" disabled={busy} onClick={showPreview}><i className="bi bi-eye me-1" />Preview</button>
              </div>
              {canEdit && (
                <>
                  <div className="col-md-4">
                    <label className="form-label small" htmlFor="mt-test">{isEmail ? "Send a test to this email" : "Send a test to this mobile number"}</label>
                    <input id="mt-test" className={`form-control ${err("to") ? "is-invalid" : ""}`} type={isEmail ? "email" : "tel"}
                      maxLength={isEmail ? 255 : 10} placeholder={isEmail ? "name@example.com" : "10-digit mobile number"}
                      value={testTo} onChange={(e) => setTestTo(e.target.value)} />
                    {err("to") && <div className="invalid-feedback">{err("to")}</div>}
                  </div>
                  <div className="col-md-auto">
                    <button type="button" className="btn btn-outline-success" disabled={busy || !testTo.trim()} onClick={sendTest}><i className="bi bi-send me-1" />Send test</button>
                  </div>
                </>
              )}
            </div>
            <p className="small text-muted mt-2 mb-0">Preview and test use example values and the text in the form, even before you save.</p>
            {preview && (isEmail ? (
              <div className="mt-3">
                <div className="small mb-1"><span className="text-muted">Subject:</span> <strong>{preview.subject}</strong></div>
                <iframe title="Email preview" srcDoc={preview.html} sandbox="" className="w-100 border rounded" style={{ height: 520, background: "#fff" }} />
              </div>
            ) : (
              <div className="mt-3">
                <div className="p-3 rounded-3 bg-light border" style={{ maxWidth: 420, whiteSpace: "pre-wrap" }}>{preview.text}</div>
                <div className="small text-muted mt-1">{preview.length} characters · {preview.parts} SMS part{(preview.parts ?? 1) > 1 ? "s" : ""}</div>
              </div>
            ))}
          </FormSection>

          <FormFooter note={data.customised ? "This text has been changed from the approved default." : undefined}>
            {canEdit && (
              <>
                <button type="button" className="btn btn-outline-secondary" disabled={busy} onClick={restore}><i className="bi bi-arrow-counterclockwise me-1" />Restore default</button>
                <button type="submit" className="btn btn-primary" disabled={busy || !dirty}><i className="bi bi-check2 me-1" />{busy ? "Saving…" : "Save"}</button>
              </>
            )}
            <button type="button" className="btn btn-light" onClick={onBack}>Back to list</button>
          </FormFooter>
        </form>
      </FormCard>
    </div>
  );
}
