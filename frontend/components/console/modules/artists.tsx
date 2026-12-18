"use client";

// Artist Management -> Artist Registration
// List: backend/views/backend/artist/list.blade.php (server-side pagination, 15/page)
// Preview (page and popup from the list): action bar with Transfer Profile / Performance Schedule / Approve / Request Changes / Reject.
// ZCC officials (role 8) only get the artists of their member States / UTs (API-side).
/* eslint-disable @next/next/no-img-element -- uploads are served by the Laravel host */
import Link from "next/link";
import { useCallback, useEffect, useState } from "react";
import { useSearchParams } from "next/navigation";
import { http } from "@/lib/api/http";
import { useConsole } from "@/context/ConsoleContext";
import { useApiData } from "../crud/useApi";
import { dash, formatDate, GENDER_OPTIONS } from "../crud/common";
import { Pagination } from "../ui/DataTable";
import PageHeader, { ErrorBox, Loader } from "../ui/PageHeader";
import { PreviewCard, RowGrid, type Row } from "../ui/Preview";
import { confirmAction, failure, promptText, success } from "../ui/alerts";
import { openCall, PerformancePanel, PerformanceScheduleDialog, type PerformanceCall, type PerformanceCentre } from "./artist-performance";
import { canRequestTransfer, ZccTransferDialog, ZccTransferPanel, type TransferTarget, type ZccTransfer } from "./zcc-transfers";
import type { Attempts } from "../ui/ArtistStatus";
import { RevisionBadge, Timeline, type Summary } from "./applications";
import { CONSOLE_BASE } from "@/lib/console-base";
import { AccountStatusBadge, AccountStatusPanel } from "./account-status";

const TYPES = { individual: "Individual Artist", group: "Artist Group", institutional: "Institute / Organization" } as const;
/** users.verified_status (3 = returned to the artist by "Request Changes"). */
const STATUSES = { "0": "Pending", "1": "Verified", "2": "Rejected", "3": "Changes Requested" } as const;

function statusBadge(s: number | null) {
  const label = s === null ? "Not Tracked" : STATUSES[String(s) as keyof typeof STATUSES] ?? "Not Tracked";
  const cls = s === 0 ? "bg-warning text-dark" : s === 1 ? "bg-success" : s === 2 ? "bg-danger" : s === 3 ? "bg-info text-dark" : "bg-secondary";
  return <span className={`badge ${cls}`}>{label}</span>;
}

type ZccInfo = { code: string | null; name: string | null; headquarters: string | null; states: string[]; state_options: { id: number; name: string }[] } | null;

type ArtistRow = {
  user_id: number;
  regno: string;
  registration_type_label: string;
  display_name: string | null;
  country_name: string | null;
  email: string | null;
  mobile: string | null;
  region_name?: string | null;
  verified_status: number | null;
  /** active | suspended | revoked (Account Suspend / Revoke). */
  account_status?: string;
  submitted_at: string | null;
  /** Profile update request waiting for approval (opens Update Requests > Review). */
  pending_update_id?: number | null;
};
type ListData = {
  items: ArtistRow[];
  meta: { current_page: number; last_page: number; total: number; from: number | null; to: number | null };
  zcc?: ZccInfo;
};

type Filters = { registration_type: string; registration_status: string; state_id: string; search: string };
const EMPTY: Filters = { registration_type: "", registration_status: "", state_id: "", search: "" };

/** /admin/artist - wrap in <Suspense> (dashboard cards link here with ?registration_status=). */
export function ArtistList() {
  const sp = useSearchParams();
  const { can, href } = useConsole();
  // Pending profile update requests open in Update Requests > Review (approve / reject there).
  const reviewHref = can("/profile-updates", "view") ? href("/profile-updates/review") : null;
  const urlStatus = sp.get("registration_status") ?? "";
  const initial: Filters = { ...EMPTY, registration_status: urlStatus };
  const [form, setForm] = useState<Filters>(initial);
  const [applied, setApplied] = useState<Filters>(initial);
  const [page, setPage] = useState(1);
  // Dashboard tiles link here with ?registration_status=; follow the link even when the list is already open.
  const [seenStatus, setSeenStatus] = useState(urlStatus);
  if (urlStatus !== seenStatus) {
    setSeenStatus(urlStatus);
    setForm(initial);
    setApplied(initial);
    setPage(1);
  }

  const qs = new URLSearchParams(Object.entries({ ...applied, page: String(page) }).filter(([, v]) => v !== ""));
  const { data, error, loading, reload } = useApiData<ListData>(`/artists?${qs}`);
  const canEdit = can("/artist", "edit");
  const [historyFor, setHistoryFor] = useState<{ id: number; name: string; regno: string | null } | null>(null);
  const [previewId, setPreviewId] = useState<number | null>(null);
  const closePreview = useCallback(() => setPreviewId(null), []);

  return (
    <div className="container-fluid artist-registration-list">
      {historyFor && <ArtistHistoryDialog artist={historyFor} reviewHref={reviewHref} onClose={() => setHistoryFor(null)} />}
      {previewId && <ArtistPreviewDialog id={previewId} onClose={closePreview} onChanged={reload} />}
      <PageHeader title="Artist Registration Management" />
      <ErrorBox message={error} />
      {data?.zcc && (
        <div className="alert alert-info d-flex flex-wrap gap-2 align-items-start">
          <i className="bi bi-geo-alt-fill mt-1" aria-hidden="true" />
          <div>
            <b>{data.zcc.name ? `${data.zcc.name} (${data.zcc.code}), ${data.zcc.headquarters}` : "Your account is not linked to a Zonal Cultural Centre."}</b>
            <div className="small">
              {data.zcc.states.length
                ? <>Showing artists of your member States / UTs: {data.zcc.states.join(", ")}.</>
                : "Ask the administrator to link your account to a Zonal Cultural Centre to see its artists."}
            </div>
          </div>
        </div>
      )}

      <div className="row mb-3">
        <div className="col-12">
          <div className="bg-light border rounded-3 shadow-sm p-3">
            <form
              onSubmit={(e) => {
                e.preventDefault();
                setApplied(form);
                setPage(1);
              }}
            >
              <div className="row align-items-end">
                <div className="col-lg-3 col-md-6 mb-3">
                  <label className="form-label fw-bold" htmlFor="registration_type">Registration Type</label>
                  <select className="form-select" id="registration_type" value={form.registration_type} onChange={(e) => setForm({ ...form, registration_type: e.target.value })}>
                    <option value="">All</option>
                    {Object.entries(TYPES).map(([v, l]) => (
                      <option key={v} value={v}>{l}</option>
                    ))}
                  </select>
                </div>
                <div className="col-lg-3 col-md-6 mb-3">
                  <label className="form-label fw-bold" htmlFor="registration_status">Registration Status</label>
                  <select className="form-select" id="registration_status" value={form.registration_status} onChange={(e) => setForm({ ...form, registration_status: e.target.value })}>
                    <option value="">All</option>
                    {Object.entries(STATUSES).map(([v, l]) => (
                      <option key={v} value={v}>{l}</option>
                    ))}
                  </select>
                </div>
                {data?.zcc && (
                  <div className="col-lg-3 col-md-6 mb-3">
                    <label className="form-label fw-bold" htmlFor="state_id">State / UT</label>
                    <select className="form-select" id="state_id" value={form.state_id} onChange={(e) => setForm({ ...form, state_id: e.target.value })}>
                      <option value="">All</option>
                      {(data.zcc.state_options ?? []).map((s) => (
                        <option key={s.id} value={s.id}>{s.name}</option>
                      ))}
                    </select>
                  </div>
                )}
                <div className="col-lg-3 col-md-6 mb-3">
                  <label className="form-label fw-bold" htmlFor="search">Search</label>
                  <input className="form-control" type="search" id="search" maxLength={255} value={form.search} onChange={(e) => setForm({ ...form, search: e.target.value })} placeholder="Registration number, name, email or mobile" />
                </div>
                <div className="col-lg-2 col-md-6 mb-3">
                  <div className="d-flex align-items-center gap-2">
                    <button type="submit" className="theme-btn rounded-2 d-inline-flex align-items-center py-2 px-4">Search</button>
                    <button
                      type="button"
                      className="border-btn rounded-2 py-2 px-3"
                      onClick={() => {
                        setForm(EMPTY);
                        setApplied(EMPTY);
                        setPage(1);
                      }}
                    >
                      Reset
                    </button>
                  </div>
                </div>
              </div>
            </form>
          </div>
        </div>
      </div>

      <div className="row py-2">
        <div className="col-12">
          {loading && !data ? (
            <Loader />
          ) : (
            <>
              <div className="table-responsive">
                <table className="table table-bordered table-data align-middle">
                  <thead>
                    <tr>
                      <th style={{ width: "5%" }}>S.No.</th>
                      <th style={{ width: "23%" }}>Registration Number / <br />Registration Type</th>
                      <th style={{ width: "20%" }}>Artist / Group / <br />Institution Name</th>
                      <th style={{ width: "15%" }}>Email / Mobile</th>
                      <th style={{ width: "10%" }}>State / UT</th>
                      <th style={{ width: "7%" }}>Status</th>
                      <th style={{ width: "8%" }}>Submission Date</th>
                      <th style={{ width: "8%" }}>Action</th>
                    </tr>
                  </thead>
                  <tbody>
                    {!data?.items.length ? (
                      <tr>
                        <td colSpan={8} className="text-center py-4">No artist registrations found.</td>
                      </tr>
                    ) : (
                      data.items.map((a, i) => (
                        <tr key={a.user_id}>
                          <td>{(data.meta.from ?? 1) + i}</td>
                          <td>{a.regno}<br />{a.registration_type_label}</td>
                          <td>{dash(a.display_name)}</td>
                          <td>
                            <span className="d-block">{dash(a.email)}</span>
                            <small className="text-muted">{dash(a.mobile)}</small>
                          </td>
                          <td>{dash(a.region_name)}</td>
                          <td>{statusBadge(a.verified_status)} <AccountStatusBadge status={a.account_status} /></td>
                          <td>{formatDate(a.submitted_at)}</td>
                          <td className="text-nowrap">
                            <button type="button" className="btn btn-sm btn-outline-info" title="Preview" aria-label={`Preview the registration of ${a.display_name ?? a.regno}`} onClick={() => setPreviewId(a.user_id)}>
                              <i className="bi bi-eye" />
                            </button>
                            <button type="button" className="btn btn-sm btn-outline-secondary ms-1" title="History" aria-label={`View history of ${a.display_name ?? a.regno}`}
                              onClick={() => setHistoryFor({ id: a.user_id, name: a.display_name ?? "", regno: a.regno })}>
                              <i className="bi bi-clock-history" />
                            </button>
                            {a.pending_update_id && reviewHref && (
                              <Link href={`${reviewHref}?id=${a.pending_update_id}`} className="btn btn-sm btn-warning ms-1" title="Pending update request: review and confirm" aria-label={`Review the update request of ${a.display_name ?? a.regno}`}>
                                <i className="bi bi-arrow-repeat me-1" />Update Request
                              </Link>
                            )}
                            {canEdit && a.verified_status === 0 && (
                              <span className="ms-1 badge bg-light text-dark border" title="Pending review">Review</span>
                            )}
                          </td>
                        </tr>
                      ))
                    )}
                  </tbody>
                </table>
              </div>
              {data && (
                <div className="d-flex flex-wrap justify-content-between align-items-center gap-2 mt-2">
                  <small className="text-muted">
                    Showing {data.meta.from ?? 0}–{data.meta.to ?? 0} of {data.meta.total}
                  </small>
                  <Pagination current={data.meta.current_page} pages={data.meta.last_page} onPage={setPage} />
                </div>
              )}
            </>
          )}
        </div>
      </div>
    </div>
  );
}

// ---- Preview ------------------------------------------------------------
type Detail = Record<string, unknown> & { [k: string]: unknown };
type PreviewData = {
  artist: Detail;
  type: keyof typeof TYPES;
  type_label: string;
  individual: Detail | null;
  group: Detail | null;
  institution: Detail | null;
  country: string | null;
  region: string | null;
  artForms: Record<string, string>;
  awards: (Detail & { award_name?: string; award_year?: number; certificate_url?: string | null; description?: string })[];
  portfolioLinks: string[];
  socialLinks: string[];
  languages: string[];
  spokenLanguages?: string[];
  rejectionReason: string | null;
  approvalRemarks: string | null;
  state_name?: string | null;
  district_name?: string | null;
  can_change_status: boolean;
  can_close_performance: boolean;
  performances: PerformanceCall[];
  performance_centres?: PerformanceCentre[];
  /** ZCC: Approve / Reject only after a completed performance. */
  performance_required?: boolean;
  changesRequested?: string | null;
  zccs?: { id: number; code: string; name: string; headquarters: string; kind?: string }[];
  /** Submission x of 3; 6-month lock / permanent block after rejections. */
  attempts?: Attempts;
  /** ZCC transfer: the pending request, past requests, ZCCs the viewer may transfer to. */
  zcc_transfer?: ZccTransfer | null;
  zcc_transfer_history?: ZccTransfer[];
  transfer_targets?: TransferTarget[];
  /** A ZCC opened the artist only because of a pending transfer to it: read-only. */
  view_only?: boolean;
};

const GENDERS: Record<string, string> = Object.fromEntries(GENDER_OPTIONS.map((g) => [String(g.value), g.label]));

function FileLink({ url, label }: { url: unknown; label: string }) {
  return url ? (
    <a href={String(url)} target="_blank" rel="noopener noreferrer" className="view">
      <i className="bi bi-file-earmark-arrow-down me-1" />
      {label}
    </a>
  ) : (
    <>—</>
  );
}

/** Which card of the preview a type-specific row belongs to; everything else goes to the first card. */
const ART_ROWS = ["Other Art Form", "Other Subgenre", "Art Form Details / Tradition", "Years of Practice", "Teacher / Guru", "Gharana", "Spoken Languages", "Institutional Affiliation",
  "Hosts Cultural Programmes", "Types of Programmes", "Typical Audience Size", "Venue Availability", "Venue Types", "Venue Facilities", "Venue Locations", "Associated Artists"];
const ABOUT_ROWS = ["Biography", "Description", "Cultural Activities", "Training / Research", "Major Events", "Collaborations"];
const FILE_ROWS = ["Identity Proof", "Identity Document", "Identity / Authorisation Document", "Authorization Letter", "Registration Certificate", "Brochure", "Organisation Logo"];
const CONTACT_ROWS = ["State / UT", "District", "City / Town / Village", "Email", "Phone", "Mailing Address"];

function LinkList({ links }: { links: string[] }) {
  return <>{links.map((l) => <div key={l}><a href={l} target="_blank" rel="noopener noreferrer">{l}</a></div>)}</>;
}

/** /admin/artist/preview?id=12 - wrap in <Suspense>. */
export function ArtistPreview() {
  const id = Number(useSearchParams().get("id")) || 0;
  return (
    <div className="container-fluid">
      <PageHeader title="Artist Registration Preview" backHref={`${CONSOLE_BASE}/artist`} />
      <ArtistPreviewBody id={id} />
    </div>
  );
}

/** Registered Artist > eye icon: the same preview (with its actions) in a popup. */
function ArtistPreviewDialog({ id, onClose, onChanged }: { id: number; onClose: () => void; onChanged: () => void }) {
  useEffect(() => {
    // Esc inside a SweetAlert prompt or a form popup on top must close only that one.
    const onKey = (e: KeyboardEvent) => e.key === "Escape" && !document.querySelector(".swal2-container, .oh-form-dialog") && onClose();
    window.addEventListener("keydown", onKey);
    document.body.classList.add("modal-open");
    return () => { window.removeEventListener("keydown", onKey); document.body.classList.remove("modal-open"); };
  }, [onClose]);

  return (
    <>
      <div className="modal d-block" role="dialog" aria-modal="true" aria-labelledby="artist-preview-title" tabIndex={-1} onClick={(e) => e.target === e.currentTarget && onClose()}>
        <div className="modal-dialog modal-xl modal-dialog-centered modal-dialog-scrollable">
          <div className="modal-content">
            <div className="modal-header">
              <h2 className="modal-title h5" id="artist-preview-title"><i className="bi bi-person-badge me-2" aria-hidden="true" />Artist Registration Preview</h2>
              <button type="button" className="btn-close" aria-label="Close" onClick={onClose} />
            </div>
            <div className="modal-body bg-light">
              <ArtistPreviewBody id={id} onChanged={onChanged} />
            </div>
            <div className="modal-footer">
              <Link href={`${CONSOLE_BASE}/artist/preview?id=${id}`} className="btn btn-outline-secondary btn-sm"><i className="bi bi-box-arrow-up-right me-1" aria-hidden="true" />Open full page</Link>
              <button type="button" className="border-btn rounded-2 py-2 px-3" onClick={onClose}>Close</button>
            </div>
          </div>
        </div>
      </div>
      <div className="modal-backdrop show" />
    </>
  );
}

function ArtistPreviewBody({ id, onChanged }: { id: number; onChanged?: () => void }) {
  const { data, error, loading, reload } = useApiData<PreviewData>(id ? `/artists/${id}` : null);
  const [busy, setBusy] = useState(false);
  const [perfOpen, setPerfOpen] = useState(false);
  const [transferOpen, setTransferOpen] = useState(false);

  if (loading && !data) return <Loader />;
  if (!data) return <ErrorBox message={error ?? "Registration not found."} />;

  const refresh = () => {
    reload();
    onChanged?.();
  };

  const a = data.artist;
  const d = (data.individual ?? data.group ?? data.institution ?? {}) as Detail;
  const artForms = Object.values(data.artForms ?? {}).join(", ");
  const photo = d.profile_photo_url ?? d.institution_logo_url;

  // approved | rejected | returned ("Request Changes": the artist corrects the profile and it comes back as Pending).
  const decide = async (status: "approved" | "rejected" | "returned") => {
    let remarks: string | null = "";
    if (status === "rejected") {
      const at = data.attempts;
      const last = at ? at.rejections + 1 >= at.max : false;
      if (!(await confirmAction(
        "Reject registration?",
        last
          ? `This is rejection ${at!.max} of ${at!.max}: the artist will be blocked permanently.`
          : `The artist will be locked for ${at?.lock_months ?? 6} months before the profile can be sent again (rejection ${(at?.rejections ?? 0) + 1} of ${at?.max ?? 3}; after ${at?.max ?? 3} the account is blocked permanently).`,
        "Yes, reject",
      ))) return;
      remarks = await promptText("Reject registration", "Reason for rejection (sent to the applicant)", true);
      if (remarks === null) return;
    } else if (status === "returned") {
      remarks = await promptText("Request changes", "What should the artist correct or add? (shown to the applicant)", true);
      if (remarks === null) return;
    } else if (!(await confirmAction("Verify registration?", "The applicant will be marked as a verified artist.", "Yes, verify"))) {
      return;
    }
    setBusy(true);
    try {
      const res = await http.patch(`/artists/${id}/status`, { status, remarks });
      await success(res.message, status === "approved" ? "Verified!" : status === "rejected" ? "Rejected!" : "Changes requested", status === "approved" ? "success" : status === "rejected" ? "alert" : "pending");
      refresh();
    } catch (e) {
      await failure(e);
    } finally {
      setBusy(false);
    }
  };

  const common: [string, React.ReactNode][] = [
    ["State / UT", dash(data.state_name ?? data.region)],
    ...(data.district_name ? ([["District", data.district_name]] as [string, React.ReactNode][]) : []),
    ["City / Town / Village", dash(a.city)],
    ["Email", dash(a.email)],
    ["Phone", dash(a.mobile)],
    ["Mailing Address", [a.address, a.pincode].filter(Boolean).join(", ") || "—"],
    ["Languages", data.languages?.length ? data.languages.join(", ") : "—"],
    ["Art Forms", artForms || "—"],
  ];

  const specific: [string, React.ReactNode][] =
    data.type === "individual"
      ? [
          ["Full Name", dash(a.full_name)],
          ["Stage Name", dash(d.stage_name)],
          ["Date of Birth", formatDate(a.dob)],
          ["Gender", GENDERS[String(a.gender)] ?? "—"],
          ["Other Art Form", dash(d.other_art_form)],
          ["Other Subgenre", dash(d.other_subgenre)],
          ["Art Form Details / Tradition", dash(d.art_tradition)],
          ["Years of Practice", dash(d.years_of_practice)],
          ["Teacher / Guru", dash(d.teacher_guru)],
          ["Gharana", dash(d.gharana)],
          ["Spoken Languages", data.spokenLanguages?.length ? data.spokenLanguages.join(", ") : "—"],
          ["Institutional Affiliation", dash(d.institutional_affiliation)],
          ["Public Profile", d.public_profile ? "Yes" : "No"],
          ["Biography", dash(d.biography)],
          ["Identity Proof", dash(d.id_proof_type)],
          ["Identity Document", <FileLink key="id" url={d.identity_document_url} label="View document" />],
        ]
      : data.type === "group"
        ? [
            ["Group Name", dash(d.group_name)],
            ["Representative", `${dash(a.full_name)}${a.designation ? ` (${a.designation})` : ""}`],
            ["Group Type", `${dash(d.group_type)}${d.other_group_type ? ` – ${d.other_group_type}` : ""}`],
            ["Establishment Year", dash(d.establishment_year)],
            ["Registration Number", dash(d.registration_number)],
            ["Total Members", dash(d.total_members)],
            ["Other Art Form", dash(d.other_art_form)],
            ["Description", dash(d.group_description)],
            ["Public Profile", d.public_profile ? "Yes" : "No"],
            ["Identity Proof", dash(d.id_proof_type)],
            ["Identity / Authorisation Document", <FileLink key="id" url={d.identity_document_url} label="View document" />],
          ]
        : [
            ["Institution Name", dash(d.institution_name)],
            ["Representative", `${dash(a.full_name)}${a.designation ? ` (${a.designation})` : ""}`],
            ["Institution Type", `${dash(d.institution_type)}${d.other_institution_type ? ` – ${d.other_institution_type}` : ""}${d.sub_category ? ` (${d.sub_category})` : ""}`],
            ["Hosts Cultural Programmes", d.hosts_programmes ? String(d.hosts_programmes).replace(/^\w/, (c) => c.toUpperCase()) : "—"],
            ["Types of Programmes", dash(d.programme_types)],
            ["Typical Audience Size", dash(d.audience_size)],
            ["Venue Availability", dash(d.venue_availability)],
            ["Venue Types", dash(d.venue_types)],
            ["Venue Facilities", dash(d.venue_facilities)],
            ["Venue Locations", dash(d.venue_locations)],
            ["Public Profile", d.public_profile ? "Yes" : "No"],
            ["Establishment Year", dash(d.establishment_year)],
            ["Registration Type / Number", [d.institution_registration_type, d.registration_number].filter(Boolean).join(" / ") || "—"],
            ["Website", d.website ? <a href={String(d.website)} target="_blank" rel="noopener noreferrer">{String(d.website)}</a> : "—"],
            ["Associated Artists", dash(d.associated_artists)],
            ["Description", dash(d.institution_description)],
            ["Cultural Activities", dash(d.cultural_activities)],
            ["Training / Research", dash(d.training_research_activities)],
            ["Major Events", dash(d.major_events)],
            ["Collaborations", dash(d.collaborations)],
            ["Authorization Letter", <FileLink key="al" url={d.authorization_letter_url} label="View letter" />],
            ["Registration Certificate", <FileLink key="rc" url={d.registration_certificate_url} label="View certificate" />],
            ["Brochure", <FileLink key="br" url={d.brochure_path_url} label="View brochure" />],
            ["Organisation Logo", <FileLink key="lg" url={d.institution_logo_url} label="View logo" />],
            ["Identity Proof", dash(d.id_proof_type)],
            ["Identity Document", <FileLink key="id" url={d.identity_document_url} label="View document" />],
          ];

  const docs = (d.supporting_document_urls ?? d.supporting_documents_urls) as string[] | undefined;

  const status = a.verified_status === null ? null : Number(a.verified_status);
  const pick = (labels: string[]) => specific.filter(([k]) => labels.includes(k));
  const mainRows = specific.filter(([k]) => ![...ART_ROWS, ...ABOUT_ROWS, ...FILE_ROWS].includes(k));
  const contactRows = common.filter(([k]) => CONTACT_ROWS.includes(k));
  const artRows = [...common.filter(([k]) => !CONTACT_ROWS.includes(k)), ...pick(ART_ROWS)];
  const fileRows = pick(FILE_ROWS);
  if (docs?.length) fileRows.push(["Supporting Documents", docs.map((u, i) => <div key={u}><FileLink url={u} label={`Document ${i + 1}`} /></div>)]);
  const linkRows: Row[] = [];
  if (data.portfolioLinks?.length) linkRows.push(["Performance Link", <LinkList key="p" links={data.portfolioLinks} />]);
  if (data.socialLinks?.length) linkRows.push(["Social Media Link", <LinkList key="s" links={data.socialLinks} />]);

  const canTransfer = canRequestTransfer(data.zcc_transfer, data.transfer_targets);
  const scheduled = openCall(data.performances ?? []);
  // ZCC: Approve (and Reject) only after the artist's performance is marked completed.
  const needsPerformance = !!data.performance_required;

  return (
    <div className="pv-page">
      {data.view_only && (
        <div className="alert alert-warning">
          <i className="bi bi-arrow-left-right me-1" aria-hidden="true" />
          <b>Transfer request:</b> {dash(data.zcc_transfer?.from_zcc)} asks your organisation to take over this artist. You can view the profile;
          it moves to your organisation only when you accept the request (Transfer of Profile panel below, or in the menu).
        </div>
      )}
      {data.rejectionReason && Number(a.verified_status) === 2 && (
        <div className="alert alert-danger"><b>Rejection reason:</b> {data.rejectionReason}</div>
      )}
      {data.approvalRemarks && Number(a.verified_status) === 1 && (
        <div className="alert alert-success"><b>Verification remarks:</b> {data.approvalRemarks}</div>
      )}
      {Number(a.verified_status) === 3 && (
        <div className="alert alert-info">
          <b>Changes requested from the artist:</b> {data.changesRequested ?? "—"}
          <div className="small mt-1">The registration returns to Pending when the artist saves the corrected profile.</div>
        </div>
      )}

      <AccountStatusPanel userId={id} onChange={refresh} />

      <div className="pv-hero">
        <div className="pv-avatar">
          {photo ? <img src={String(photo)} alt="Profile" /> : <i className="bi bi-person-fill" aria-hidden="true" />}
        </div>
        <div className="pv-hero-main">
          <div className="pv-name">{dash(d.group_name ?? d.institution_name ?? a.full_name)}</div>
          <div className="pv-type">{data.type_label}</div>
          {statusBadge(status)}
        </div>
        <dl className="pv-hero-facts">
          <div><dt>Registration Number</dt><dd className="text-wine">{dash(a.regno)}</dd></div>
          <div><dt>Art Form</dt><dd>{artForms || "—"}</dd></div>
          <div>
            <dt>Performance Link</dt>
            <dd>
              {data.portfolioLinks?.length ? (
                data.portfolioLinks.map((l, i) => (
                  <a key={l} href={l} target="_blank" rel="noopener noreferrer" className="pv-verify-link d-block">
                    <i className="bi bi-play-circle me-1" aria-hidden="true" />Watch performance{data.portfolioLinks.length > 1 ? ` ${i + 1}` : ""}
                  </a>
                ))
              ) : (
                <span className="text-danger">No performance link provided</span>
              )}
            </dd>
          </div>
          {data.attempts && (
            <div>
              <dt>Submission</dt>
              <dd>
                {data.attempts.blocked ? "Permanently blocked" : `${data.attempts.submission} of ${data.attempts.max}`}
                {data.attempts.rejections > 0 && <small className="d-block text-muted fw-normal">Rejected {data.attempts.rejections} time{data.attempts.rejections > 1 ? "s" : ""} before.</small>}
              </dd>
            </div>
          )}
        </dl>
      </div>

      <div>
          <PreviewCard icon="bi-person-vcard" title={data.type === "individual" ? "Artist Identity" : data.type === "group" ? "Group Details" : "Organisation Details"}>
            <RowGrid rows={mainRows} />
          </PreviewCard>
          <PreviewCard icon="bi-palette" title={data.type === "institutional" ? "Art Forms & Programmes" : "Artistic Profile"}>
            <RowGrid rows={artRows} />
          </PreviewCard>
          <PreviewCard icon="bi-card-text" title="About"><RowGrid rows={pick(ABOUT_ROWS)} wide /></PreviewCard>
          <PreviewCard icon="bi-geo-alt" title="Contact & Location"><RowGrid rows={contactRows} /></PreviewCard>
          <PreviewCard icon="bi-file-earmark-text" title="Documents"><RowGrid rows={fileRows} /></PreviewCard>
          {linkRows.length > 0 && <PreviewCard icon="bi-link-45deg" title="Links"><RowGrid rows={linkRows} wide /></PreviewCard>}

          {data.awards?.length > 0 && (
            <PreviewCard icon="bi-award" title="Awards">
              <div className="table-responsive">
                <table className="table pv-awards mb-0">
                  <thead>
                    <tr><th>Award</th><th>Year</th><th>Description</th><th>Certificate</th></tr>
                  </thead>
                  <tbody>
                    {data.awards.map((aw, i) => (
                      <tr key={i}>
                        <td>{dash(aw.award_name)}</td>
                        <td>{dash(aw.award_year)}</td>
                        <td>{dash(aw.description)}</td>
                        <td><FileLink url={aw.certificate_url} label="View" /></td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            </PreviewCard>
          )}
        </div>

      {data.zccs && (
        <div className="pv-zcc">
          <i className="bi bi-geo-alt" aria-hidden="true" />
          <div>
            <h2>{data.zccs.some((z) => z.kind === "institution") ? "Verifying Organisation" : "Zonal Cultural Centre"}</h2>
            {data.zccs.length ? (
              data.zccs.map((z) => <div key={z.id}>{z.name} ({z.code}), {z.headquarters}</div>)
            ) : (
              <span className="text-muted">No ZCC mapped to this State / UT.</span>
            )}
          </div>
        </div>
      )}

      <div className="pv-bottom">
        <PerformancePanel artistId={id} calls={data.performances ?? []} canClose={data.can_close_performance} onChanged={refresh} />
        <ZccTransferPanel pending={data.zcc_transfer} history={data.zcc_transfer_history} onChanged={refresh} />
      </div>

      {perfOpen && (
        <PerformanceScheduleDialog artistId={id} open={scheduled} centres={data.performance_centres ?? []} onClose={() => setPerfOpen(false)} onSaved={() => { setPerfOpen(false); refresh(); }} />
      )}
      {transferOpen && canTransfer && (
        <ZccTransferDialog artistId={id} targets={data.transfer_targets ?? []} onClose={() => setTransferOpen(false)} onSent={() => { setTransferOpen(false); refresh(); }} />
      )}

      {(canTransfer || data.can_change_status) && (
        <div className="pv-actions">
          {data.can_change_status && needsPerformance && (
            <div className="pv-actions-note">
              <i className="bi bi-mic me-1" aria-hidden="true" />
              {scheduled
                ? "Verify and Reject unlock once the scheduled performance is marked completed."
                : "Schedule a performance (online or offline) and mark it completed to unlock Verify and Reject."}
            </div>
          )}
          {canTransfer && (
            <button type="button" className="btn btn-outline-secondary" disabled={busy} aria-haspopup="dialog" onClick={() => setTransferOpen(true)}>
              <i className="bi bi-arrow-left-right me-1" aria-hidden="true" /> Transfer Profile
            </button>
          )}
          {data.can_change_status && (
            <>
              <button type="button" className="btn btn-outline-primary" disabled={busy} aria-haspopup="dialog" onClick={() => setPerfOpen(true)}>
                <i className="bi bi-calendar-event me-1" aria-hidden="true" /> {scheduled ? "Reschedule Performance" : "Performance Schedule"}
              </button>
              <button type="button" className="btn btn-success" disabled={busy || needsPerformance} title={needsPerformance ? "Available after the performance is completed" : undefined} onClick={() => decide("approved")}>
                <i className="bi bi-check-lg me-1" aria-hidden="true" /> Verify
              </button>
              <button type="button" className="btn btn-outline-primary" disabled={busy} onClick={() => decide("returned")}>
                <i className="bi bi-pencil-square me-1" aria-hidden="true" /> Request Changes
              </button>
              <button type="button" className="btn btn-danger" disabled={busy || needsPerformance} title={needsPerformance ? "Available after the performance is completed" : undefined} onClick={() => decide("rejected")}>
                <i className="bi bi-x-lg me-1" aria-hidden="true" /> Reject
              </button>
            </>
          )}
        </div>
      )}
    </div>
  );
}

/** Registered Artist > History: the artist's whole history in a popup (same as their My Application > History). */
function ArtistHistoryDialog({ artist, reviewHref, onClose }: { artist: { id: number; name: string; regno: string | null }; reviewHref: string | null; onClose: () => void }) {
  const { data, error, loading } = useApiData<{ events: Parameters<typeof Timeline>[0]["events"]; revisions: (Summary & { decided_by: string | null })[] }>(`/artists/${artist.id}/history`);

  useEffect(() => {
    const onKey = (e: KeyboardEvent) => e.key === "Escape" && onClose();
    window.addEventListener("keydown", onKey);
    document.body.classList.add("modal-open");
    return () => { window.removeEventListener("keydown", onKey); document.body.classList.remove("modal-open"); };
  }, [onClose]);

  return (
    <>
      <div className="modal d-block" role="dialog" aria-modal="true" aria-labelledby="artist-history-title" tabIndex={-1} onClick={(e) => e.target === e.currentTarget && onClose()}>
        <div className="modal-dialog modal-lg modal-dialog-centered modal-dialog-scrollable">
          <div className="modal-content">
            <div className="modal-header">
              <h2 className="modal-title h5" id="artist-history-title">
                <i className="bi bi-clock-history me-2" aria-hidden="true" />History · {artist.name || "Artist"}
                {artist.regno && <small className="text-muted ms-2">{artist.regno}</small>}
              </h2>
              <button type="button" className="btn-close" aria-label="Close" onClick={onClose} />
            </div>
            <div className="modal-body">
              {loading && !data ? <Loader /> : error ? <ErrorBox message={error} /> : data && (
                <>
                  <h3 className="h6 fw-bold mb-3"><i className="bi bi-activity me-1" aria-hidden="true" />Activity</h3>
                  <Timeline events={data.events} />
                  {data.revisions.length > 0 && (
                    <>
                      <h3 className="h6 fw-bold mt-4 mb-2"><i className="bi bi-list-ol me-1" aria-hidden="true" />Update Requests</h3>
                      <div className="table-responsive">
                        <table className="table table-bordered table-sm align-middle mb-0">
                          <thead><tr><th>#</th><th>Status</th><th>Submitted</th><th>Decided</th>{reviewHref && <th>Action</th>}</tr></thead>
                          <tbody>
                            {data.revisions.map((r) => (
                              <tr key={r.id}>
                                <td>{r.number}</td>
                                <td><RevisionBadge status={r.status} />{r.decided_by && <small className="d-block text-muted">by {r.decided_by}</small>}</td>
                                <td>{formatDate(r.submitted_at)}</td>
                                <td>{formatDate(r.decided_at)}</td>
                                {reviewHref && (
                                  <td>
                                    <Link href={`${reviewHref}?id=${r.id}`} className={`btn btn-sm ${r.status === "submitted" ? "btn-warning" : "btn-outline-info"}`}>
                                      {r.status === "submitted" ? <><i className="bi bi-check2-square me-1" />Review &amp; Confirm</> : <><i className="bi bi-eye me-1" />View</>}
                                    </Link>
                                  </td>
                                )}
                              </tr>
                            ))}
                          </tbody>
                        </table>
                      </div>
                    </>
                  )}
                </>
              )}
            </div>
            <div className="modal-footer">
              <button type="button" className="border-btn rounded-2 py-2 px-3" onClick={onClose}>Close</button>
            </div>
          </div>
        </div>
      </div>
      <div className="modal-backdrop show" />
    </>
  );
}
