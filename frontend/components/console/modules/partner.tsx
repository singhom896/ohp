"use client";

// Engagement Partner console (role 11, /partner/*): dashboard, organisation
// profile, artist search / profiles / shortlist, engagement requests,
// bookings & history and reports. Opportunities themselves live in bookings.tsx.
// Backend: App\Http\Controllers\Api\V1\Partner\*. No payment anywhere.
/* eslint-disable @next/next/no-img-element -- uploads are served by the Laravel host */
import Link from "next/link";
import { useEffect, useMemo, useState } from "react";
import { useRouter, useSearchParams } from "next/navigation";
import { http, toFormData } from "@/lib/api/http";
import { ApiError } from "@/lib/api/client";
import { useAuth } from "@/context/AuthContext";
import { useApiData } from "../crud/useApi";
import { dash, formatDate } from "../crud/common";
import { Pagination } from "../ui/DataTable";
import { ErrorBox, Loader } from "../ui/PageHeader";
import PageBand from "../ui/PageBand";
import Chips from "../ui/Chips";
import FormCard from "../ui/FormCard";
import { failure, deleted, success } from "../ui/alerts";
import { downloadCsv } from "../ui/csv";
import { socialErrors, socialPayload, type SocialLink } from "@/lib/social";
import SocialLinksEditor from "@/components/common/SocialLinksEditor";
import SearchSelect from "@/components/common/SearchSelect";
import { FileInput, FormErrorNote, SelectInput, TextArea, TextInput, toOptions } from "../ui/fields";
import { liveCheck, validateBeforeSubmit } from "@/lib/form-check";
import {
  BOOKING_BADGE, INTEREST_BADGE, Kpi, Panel, ReqBadge, Stars, StatusTabs, dateRange,
  type MatchState, type Meta, type Requirement,
} from "./bookings";
import { AvailabilityCalendar } from "./calendar";
import { ART_FORM_COLORS, CategoryDonut, Kpi as DashKpi, fmt, monthLabel, niceMax, when, type DonutPart } from "./dashboard";
import { CONSOLE_BASE } from "@/lib/console-base";
import { Check } from "./artist-profile";

/** `value` when it is one of `allowed`, otherwise the first of them. */
function pick<T extends string>(value: string | null, allowed: readonly [T, ...T[]]): T {
  return allowed.find((a) => a === value) ?? allowed[0];
}

type IdName = { id: number; name: string };
type Artist = {
  id: number; name: string; type: string; type_key: "individual" | "group" | "organisation"; regno: string | null;
  location: string; art_forms: string[]; photo: string | null; accredited: boolean; shortlisted?: boolean;
  email?: string | null; mobile?: string | null;
};

function Avatar({ src, icon = "bi-person" }: { src: string | null; icon?: string }) {
  return <span className="bk-avatar">{src ? <img src={src} alt="" /> : <i className={`bi ${icon}`} aria-hidden="true" />}</span>;
}

const TYPE_ICON: Record<Artist["type_key"], string> = { individual: "bi-person", group: "bi-people", organisation: "bi-building" };

// ================================================================ dashboard

type DashboardData = {
  organisation: string; partner_type: string; logo: string | null;
  profile: { completion: number; complete: boolean; verified: boolean };
  stats: Record<"opportunities" | "live" | "drafts" | "requests_sent" | "awaiting" | "interested" | "to_book" | "artists_reached" | "confirmed" | "completed" | "shortlisted", number> & { average_rating: number | null };
  upcoming: (MatchState & { requirement_id: number; title: string; event_date: string; venue: string | null; artist: string })[];
  responses: (MatchState & { requirement_id: number; title: string; event_date: string; artist: string })[];
  unread_notifications: number;
};

type ActivityRow = { month: string; requests: number; accepted: number; bookings: number };
type ReportData = {
  by_status: Record<string, number>;
  by_art_form: { name: string | null; c: number }[];
  by_category: { name: string | null; c: number }[];
  activity: ActivityRow[];
  opportunities: Requirement[];
};

/** /partner/dashboard: same design as the staff and artist dashboards (dashboard.tsx). */
export function PartnerDashboard() {
  const { data, error, loading } = useApiData<DashboardData>("/partner/dashboard");
  const report = useApiData<ReportData>("/partner/reports");
  if (loading && !data) return <Loader />;
  if (!data) return <ErrorBox message={error ?? "Unable to load the dashboard."} />;
  return <PartnerDashboardView data={data} report={report.data} reportError={report.error} />;
}

/** Shortcut tile on the dashboard. The unread count is also in the hint, so the badge is hidden from screen readers. */
function QuickAction({ href, icon, label, hint, tone = "", primary, count = 0 }: { href: string; icon: string; label: string; hint: string; tone?: string; primary?: boolean; count?: number }) {
  return (
    <Link href={href} className={`pt-quick-item ${primary ? "is-primary" : tone}`}>
      <span className="pt-quick-icon" aria-hidden="true">
        <i className={`bi ${icon}`} />
        {count > 0 && <b className="pt-quick-count">{count > 99 ? "99+" : count}</b>}
      </span>
      <span className="pt-quick-text">
        <span className="pt-quick-label">{label}</span>
        <small>{hint}</small>
      </span>
    </Link>
  );
}

export function PartnerDashboardView({ data, report, reportError }: { data: DashboardData; report: ReportData | null; reportError?: string | null }) {
  const s = data.stats;
  const awaitingShare = s.requests_sent ? Math.round((s.awaiting / s.requests_sent) * 100) : 0;

  return (
    <div className="oh-dash">
      <PartnerWelcome data={data} />

      {!data.profile.complete && (
        <div className="alert alert-warning d-flex flex-wrap align-items-center gap-2 mb-0">
          <i className="bi bi-building-gear" aria-hidden="true" />
          <span className="flex-grow-1">Your organisation profile is {data.profile.completion}% complete. Complete it to post opportunities and send engagement requests.</span>
          <Link href={`${CONSOLE_BASE}/profile`} className="cms-btn rounded-2 py-1 px-3">Complete Profile</Link>
        </div>
      )}

      <section className="oh-kpis oh-kpis-8" aria-label="Key figures">
        <DashKpi tone="kpi-peach" icon="bi-megaphone" label="Opportunities Posted" value={s.opportunities} href={`${CONSOLE_BASE}/requirements`}>
          <div className="oh-kpi-foot">{fmt(s.live)} live · {fmt(s.drafts)} {s.drafts === 1 ? "draft" : "drafts"}</div>
        </DashKpi>
        <DashKpi tone="kpi-sky" icon="bi-send-check" label="Requests Sent" value={s.requests_sent} href={`${CONSOLE_BASE}/engagements`} />
        <DashKpi tone="kpi-amber" icon="bi-hourglass-split" label="Awaiting Reply" value={s.awaiting} href={`${CONSOLE_BASE}/engagements?status=awaiting`}>
          <div className="oh-kpi-progress" role="progressbar" aria-label="Requests awaiting reply" aria-valuenow={awaitingShare} aria-valuemin={0} aria-valuemax={100}>
            <span style={{ width: `${Math.max(awaitingShare, s.awaiting ? 6 : 0)}%` }} />
          </div>
          <div className="oh-kpi-foot">{awaitingShare}% of requests sent</div>
        </DashKpi>
        <DashKpi tone="kpi-green" icon="bi-hand-thumbs-up" label="Accepted / Interested" value={s.interested} href={`${CONSOLE_BASE}/engagements?status=accepted&source=all`}>
          <div className="oh-kpi-foot">{fmt(s.to_book)} to be booked</div>
        </DashKpi>
        <DashKpi tone="kpi-mint" icon="bi-calendar2-check" label="Confirmed Bookings" value={s.confirmed} href={`${CONSOLE_BASE}/partner-bookings?status=confirmed`} />
        <DashKpi tone="kpi-lilac" icon="bi-flag" label="Completed" value={s.completed} href={`${CONSOLE_BASE}/partner-bookings?status=completed`}>
          {s.average_rating !== null && <div className="oh-kpi-foot">Average rating {s.average_rating} / 5</div>}
        </DashKpi>
        <DashKpi tone="kpi-rose" icon="bi-star" label="Shortlisted Artists" value={s.shortlisted} href={`${CONSOLE_BASE}/shortlist`} />
        <DashKpi tone="kpi-teal" icon="bi-people" label="Artists Reached" value={s.artists_reached} href={`${CONSOLE_BASE}/engagements?source=all`}>
          <div className="oh-kpi-foot">matched or invited</div>
        </DashKpi>
      </section>

      <nav className="pt-quick" aria-label="Quick actions">
        <QuickAction primary href={`${CONSOLE_BASE}/requirements/create`} icon="bi-plus-lg" label="Post Opportunity" hint="Invite artists to apply" />
        <QuickAction tone="kpi-peach" href={`${CONSOLE_BASE}/find-artists`} icon="bi-search" label="Search Artists" hint="Find by art form or place" />
        <QuickAction tone="kpi-sky" href={`${CONSOLE_BASE}/engagements`} icon="bi-send-check" label="Engagement Requests" hint="Track artists' replies" />
        <QuickAction tone="kpi-mint" href={`${CONSOLE_BASE}/partner-bookings`} icon="bi-calendar2-check" label="Bookings & History" hint="Upcoming and past events" />
        <QuickAction tone="kpi-amber" href={`${CONSOLE_BASE}/notifications`} icon="bi-bell" label="Notifications" hint={data.unread_notifications ? `${fmt(data.unread_notifications)} unread` : "You're all caught up"} count={data.unread_notifications} />
        <QuickAction tone="kpi-lilac" href="#reports" icon="bi-bar-chart-line" label="Reports" hint="Charts and totals" />
      </nav>

      {report ? (
        <div className="oh-row-2">
          <section className="oh-card oh-panel" aria-labelledby="pt-activity-title">
            <div className="oh-panel-head">
              <h2 id="pt-activity-title"><i className="bi bi-bar-chart-fill" aria-hidden="true" /> Engagement Trend</h2>
              <span className="oh-act-meta">Last 6 months</span>
            </div>
            <ActivityChart rows={report.activity} />
          </section>
          <OpportunityBreakdown report={report} />
        </div>
      ) : reportError ? <ErrorBox message={reportError} /> : <Loader />}

      <div className="oh-row-2 oh-wide-left">
        <section className="oh-card oh-panel" aria-labelledby="pt-responses-title">
          <div className="oh-panel-head">
            <h2 id="pt-responses-title"><i className="bi bi-clock-history" aria-hidden="true" /> Latest Responses</h2>
            <Link href={`${CONSOLE_BASE}/engagements?source=all`} className="oh-viewall">View All <i className="bi bi-arrow-right" aria-hidden="true" /></Link>
          </div>
          {!data.responses.length ? <p className="oh-empty">No responses yet.</p> : (
            <ul className="oh-activity">
              {data.responses.map((r) => (
                <li key={r.match_id}>
                  <span className={`oh-act-icon ${r.interest === "not_available" ? "act-rejected" : "act-approved"}`} aria-hidden="true"><i className={`bi ${r.interest === "not_available" ? "bi-x-lg" : "bi-check-lg"}`} /></span>
                  <div>
                    <div className="oh-act-title"><b>{r.interest_label}</b> – {r.artist}</div>
                    <div className="oh-act-meta"><Link href={`${CONSOLE_BASE}/requirements/view?id=${r.requirement_id}`}>{r.title}</Link></div>
                  </div>
                  {r.responded_at && <time className="oh-act-time" dateTime={r.responded_at}>{when(r.responded_at)}</time>}
                </li>
              ))}
            </ul>
          )}
        </section>

        <section className="oh-card oh-panel" aria-labelledby="pt-upcoming-title">
          <div className="oh-panel-head">
            <h2 id="pt-upcoming-title"><i className="bi bi-calendar3" aria-hidden="true" /> Upcoming Bookings</h2>
            <Link href={`${CONSOLE_BASE}/partner-bookings?status=confirmed`} className="oh-viewall">View All <i className="bi bi-arrow-right" aria-hidden="true" /></Link>
          </div>
          {!data.upcoming.length ? <p className="oh-empty">No upcoming bookings.</p> : (
            <div className="table-responsive">
              <table className="oh-table">
                <thead><tr><th>Opportunity</th><th>Artist</th><th>Venue</th><th>Event Date</th><th>Status</th></tr></thead>
                <tbody>
                  {data.upcoming.map((b) => (
                    <tr key={b.match_id}>
                      <td className="oh-wrap"><Link href={`${CONSOLE_BASE}/requirements/view?id=${b.requirement_id}`}>{b.title}</Link></td>
                      <td className="oh-wrap">{b.artist}</td>
                      <td className="oh-wrap">{b.venue || "—"}</td>
                      <td>{formatDate(b.event_date)}</td>
                      <td><span className="oh-status">{b.booking_label}</span></td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          )}
        </section>
      </div>

      {report && <OpportunityReport rows={report.opportunities} />}
    </div>
  );
}

/** Welcome band with the organisation's logo (or a prompt to add one) and its verification state. */
function PartnerWelcome({ data }: { data: DashboardData }) {
  const p = data.profile;
  const [tone, icon, label] = p.verified ? ["", "bi-check-lg", "Verified organisation"]
    : !p.complete ? [" is-incomplete", "bi-exclamation-lg", "Profile incomplete"]
      : [" is-review", "bi-stopwatch", "Not verified yet"];
  return (
    <section className="oh-card oh-welcome" aria-label="Welcome">
      <div className="oh-welcome-text">
        <h1>Welcome, {data.organisation}</h1>
        <p>{data.partner_type} · Engagement Partner. Discover artists, post opportunities and manage bookings.</p>
      </div>
      <span className="oh-welcome-avatar">
        {data.logo ? <img className="oh-welcome-photo oh-welcome-logo" src={data.logo} alt={`Logo of ${data.organisation}`} /> : (
          <Link href={`${CONSOLE_BASE}/profile`} className="oh-welcome-photo oh-welcome-photo--empty" title="Add your organisation's logo">
            <i className="bi bi-building" aria-hidden="true" />
            <span>Add logo</span>
          </Link>
        )}
        <span className={`oh-welcome-verified${tone}`} title={label}>
          <i className={`bi ${icon}`} aria-hidden="true" />
          <span className="visually-hidden">{label}</span>
        </span>
      </span>
    </section>
  );
}

const ACTIVITY_SERIES = [
  { key: "requests", label: "Requests Sent", color: "#1f6fc0" },
  { key: "accepted", label: "Accepted / Interested", color: "#02a8b0" },
  { key: "bookings", label: "Bookings", color: "#fe8902" },
] as const;

/** Per month: requests sent, accepted and booked side by side. */
function ActivityChart({ rows }: { rows: ActivityRow[] }) {
  if (!rows.some((r) => r.requests || r.accepted || r.bookings)) return <p className="oh-empty">No engagement activity in the last 6 months.</p>;
  const W = 640, H = 220, L = 40, R = 10, T = 18, B = 24, GAP = 2;
  const max = niceMax(Math.max(...rows.flatMap((r) => ACTIVITY_SERIES.map((x) => r[x.key]))));
  const plotH = H - T - B;
  const band = (W - L - R) / rows.length;
  const bw = Math.min(22, band * 0.22);
  const y = (v: number) => T + plotH - (v / max) * plotH;
  const group = bw * ACTIVITY_SERIES.length + GAP * (ACTIVITY_SERIES.length - 1);
  return (
    <>
      <div className="oh-chart">
        <svg viewBox={`0 0 ${W} ${H}`} role="img" aria-label={`Engagement per month. ${rows.map((r) => `${monthLabel(r.month)}: ${r.requests} sent, ${r.accepted} accepted, ${r.bookings} booked`).join("; ")}`}>
          {[0, 1, 2, 3, 4, 5].map((i) => (max / 5) * i).map((t) => (
            <g key={t}>
              <line x1={L} x2={W - R} y1={y(t)} y2={y(t)} stroke="#ebe6df" />
              <text x={L - 8} y={y(t) + 4} textAnchor="end" fontSize="11" fill="#14213d">{fmt(t)}</text>
            </g>
          ))}
          {rows.map((r, i) => {
            const cx = L + band * i + band / 2;
            return (
              <g key={r.month}>
                {ACTIVITY_SERIES.map((x, j) => {
                  const v = r[x.key];
                  const x0 = cx - group / 2 + j * (bw + GAP);
                  return v > 0 && (
                    <g key={x.key}>
                      <title>{`${monthLabel(r.month)} · ${x.label}: ${fmt(v)}`}</title>
                      {/* Rounded at the top, square on the baseline. */}
                      <path d={`M${x0},${y(0)} V${y(v) + 4} q0,-4 4,-4 h${bw - 8} q4,0 4,4 V${y(0)} Z`} fill={x.color} />
                      <text x={x0 + bw / 2} y={y(v) - 5} textAnchor="middle" fontSize="11.5" fontWeight="600" fill="#14213d">{fmt(v)}</text>
                    </g>
                  );
                })}
                <text x={cx} y={H - 7} textAnchor="middle" fontSize="11.5" fontWeight="500" fill="#14213d">{monthLabel(r.month)}</text>
              </g>
            );
          })}
        </svg>
      </div>
      <div className="oh-legend">
        {ACTIVITY_SERIES.map((x) => <span key={x.key}><i className="oh-swatch" style={{ background: x.color }} /> {x.label}</span>)}
      </div>
    </>
  );
}

const STATUS_PARTS = [
  { key: "open", label: "Open", color: "#198754" },
  { key: "booked", label: "Booked", color: "#1f6fc0" },
  { key: "closed", label: "Closed", color: "#6b7a8f" },
  { key: "cancelled", label: "Cancelled", color: "#c0392b" },
];
const BREAKDOWNS = {
  status: { label: "Status", icon: "bi-list-check" },
  category: { label: "Category", icon: "bi-tags" },
  art_form: { label: "Art Form", icon: "bi-palette" },
} as const;

/** "Opportunities by Status" with a dropdown for Category / Art Form. */
function OpportunityBreakdown({ report }: { report: ReportData }) {
  const [view, setView] = useState<keyof typeof BREAKDOWNS>("status");
  const { label, icon } = BREAKDOWNS[view];
  let parts: DonutPart[];
  if (view === "status") {
    parts = STATUS_PARTS.map((p) => ({ ...p, value: Number(report.by_status[p.key] ?? 0) })).filter((p) => p.value > 0);
  } else {
    // The 7 largest categories, the rest together as "Others".
    const rows = report.by_category.map((r) => ({ name: r.name ?? "Not given", value: Number(r.c) }));
    const rest = rows.slice(7).reduce((n, r) => n + r.value, 0);
    parts = [...rows.slice(0, 7), ...(rest ? [{ name: "Others", value: rest }] : [])]
      .map((r, i) => ({ key: `${r.name}-${i}`, label: r.name, value: r.value, color: ART_FORM_COLORS[i] }));
  }
  return (
    <section className="oh-card oh-panel" aria-labelledby="pt-breakdown-title">
      <div className="oh-panel-head">
        <h2 id="pt-breakdown-title"><i className="bi bi-pie-chart-fill" aria-hidden="true" /> Opportunities by {label}</h2>
        <label className="oh-view-select">
          <i className={`bi ${icon} oh-view-icon`} aria-hidden="true" />
          <select aria-label="Show opportunities by" value={view} onChange={(e) => setView(e.target.value as typeof view)}>
            {Object.entries(BREAKDOWNS).map(([k, b]) => <option key={k} value={k}>By {b.label}</option>)}
          </select>
          <i className="bi bi-chevron-down oh-view-caret" aria-hidden="true" />
        </label>
      </div>
      {/* One opportunity can ask for several art forms, so those are bars, not shares of a whole. */}
      {view === "art_form" ? <BarList rows={report.by_art_form.slice(0, 8).map((r) => ({ name: r.name, value: Number(r.c) }))} />
        : parts.length ? <CategoryDonut parts={parts} label={`Opportunities by ${label.toLowerCase()}`} />
          : <p className="oh-empty">No opportunities yet.</p>}
    </section>
  );
}

const REPORT_ROWS = 10;

/** Engagement report: the latest opportunities with their figures; the CSV has all of them. */
function OpportunityReport({ rows }: { rows: Requirement[] }) {
  function exportCsv() {
    downloadCsv("engagement-report.csv",
      ["Reference", "Title", "Category", "Art Form", "Event Date", "Status", "Artists Reached", "Requests Sent", "Accepted", "Declined", "Booked"],
      rows.map((r) => [r.reference, r.title, r.programme_type ?? "", r.art_form ?? "", r.event_date, r.status_label,
        r.stats?.matched ?? 0, r.stats?.invited ?? 0, r.stats?.interested ?? 0, r.stats?.declined ?? 0, r.stats?.booked ?? 0]));
  }
  return (
    <section className="oh-card oh-panel" id="reports" aria-labelledby="pt-report-title">
      <div className="oh-panel-head flex-wrap">
        <h2 id="pt-report-title"><i className="bi bi-table" aria-hidden="true" /> Engagement Report</h2>
        <div className="d-flex align-items-center gap-3">
          <Link href={`${CONSOLE_BASE}/requirements`} className="oh-viewall">View All <i className="bi bi-arrow-right" aria-hidden="true" /></Link>
          {rows.length > 0 && <button type="button" className="border-btn rounded-2 py-1 px-3" onClick={exportCsv}><i className="bi bi-download me-1" aria-hidden="true" />Export CSV</button>}
        </div>
      </div>
      {!rows.length ? <p className="oh-empty">No opportunities yet.</p> : (
        <>
          <div className="table-responsive">
            <table className="oh-table">
              <thead><tr><th>Reference</th><th>Opportunity</th><th>Event Date</th><th>Reached</th><th>Requests</th><th>Accepted</th><th>Declined</th><th>Booked</th><th>Status</th></tr></thead>
              <tbody>
                {rows.slice(0, REPORT_ROWS).map((r) => (
                  <tr key={r.id}>
                    <td><Link href={`${CONSOLE_BASE}/requirements/view?id=${r.id}`}>{r.reference}</Link></td>
                    <td className="oh-wrap">{r.title}</td>
                    <td>{dateRange(r)}</td>
                    <td>{r.stats?.matched ?? 0}</td><td>{r.stats?.invited ?? 0}</td><td>{r.stats?.interested ?? 0}</td><td>{r.stats?.declined ?? 0}</td><td>{r.stats?.booked ?? 0}</td>
                    <td><ReqBadge r={r} /></td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
          {rows.length > REPORT_ROWS && <p className="oh-act-meta mt-2 mb-0">Showing the latest {REPORT_ROWS} of {fmt(rows.length)}. Export CSV includes all of them.</p>}
        </>
      )}
    </section>
  );
}

// ================================================================ profile

type ProfileData = {
  profile: Record<string, string | null>;
  social_links: SocialLink[];
  completion: number; complete: boolean; verified: boolean; missing: string[];
  options: { partner_types: string[]; genders: { value: string; label: string }[]; states: IdName[]; districts: (IdName & { state_id: number })[] };
  account: { regno: string | null; role: string | null; email_verified: boolean; mobile_verified: boolean };
  /** "state_id" / "district_id" when given at registration: read-only. */
  location_locked?: string[];
  /** DPDP Declaration & Consent as last given (consent log). */
  consents?: { declaration: boolean; privacy: boolean };
};
const PROFILE_FIELDS = ["first_name", "last_name", "gender", "email", "mobile",
  "organisation_name", "partner_type", "designation", "description", "address", "state_id", "district_id",
  "city", "pincode", "official_email", "contact_number", "website", "document_name", "document_no"] as const;
type ProfileForm = Record<(typeof PROFILE_FIELDS)[number], string>;

const FIELD_LABELS: Record<string, string> = {
  organisation_name: "Organisation Name", partner_type: "Organisation Type", contact_person: "Contact Person (first / last name)", description: "Organisation Description",
  address: "Registered Address", state_id: "State / UT", district_id: "District", city: "City", pincode: "PIN Code",
  official_email: "Official Email", contact_number: "Contact Number",
  document_name: "Document Name", document_no: "Document No.", document_path: "Supporting Document (upload)",
};

/** /partner/profile: Update Profile (organisation + account / login details in one form). */
export function PartnerProfile() {
  const { data, error, loading, setData } = useApiData<ProfileData>("/partner/profile");
  if (loading && !data) return <Loader />;
  if (!data) return <ErrorBox message={error ?? "Unable to load your profile."} />;
  return <PartnerProfileForm data={data} onSaved={setData} />;
}

function PartnerProfileForm({ data, onSaved }: { data: ProfileData; onSaved: (d: ProfileData) => void }) {
  const router = useRouter();
  const initial = useMemo(() => Object.fromEntries(PROFILE_FIELDS.map((k) => [k, data.profile[k] ?? ""])) as ProfileForm, [data.profile]);
  const [f, setF] = useState<ProfileForm>(initial);
  const initialSocial = useMemo(() => data.social_links ?? [], [data.social_links]);
  const [social, setSocial] = useState<SocialLink[]>(initialSocial);
  const initialConsent = useMemo(() => ({ declaration: !!data.consents?.declaration, privacy: !!data.consents?.privacy }), [data.consents]);
  const [consent, setConsent] = useState(initialConsent);
  const [logo, setLogo] = useState<File | null>(null);
  const [doc, setDoc] = useState<File | null>(null);
  const [errors, setErrors] = useState<Record<string, string[]>>({});
  const [busy, setBusy] = useState(false);
  const [fileKey, setFileKey] = useState(0);
  const set = (k: keyof ProfileForm) => (v: string) => setF((c) => ({ ...c, [k]: v }));
  const err = (k: string) => errors[k]?.[0];
  const districts = data.options.districts.filter((d) => String(d.state_id) === f.state_id);
  const { verify } = useAuth();
  // State / UT and District given at registration are read-only (the API keeps them unchanged too).
  const locked = (k: string) => data.location_locked?.includes(k) ?? false;
  const locationHelp = (k: string) => (locked(k) ? "Given at registration; cannot be changed." : "Cannot be changed once saved.");

  async function save(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();
    const submitter = (e.nativeEvent as SubmitEvent).submitter as HTMLButtonElement | null;
    const action = submitter?.value === "draft" ? "draft" : "save";
    // Check every rule before sending; "Save Progress" may leave required fields empty (as the API allows).
    const socialErr: Record<string, string[]> = Object.fromEntries(Object.entries(socialErrors(social)).map(([k, m]) => [k, [m]]));
    // DPDP Declaration & Consent: required to save the profile ("Save Progress" may skip them).
    if (action === "save" && !consent.declaration) socialErr.declaration = ["Please confirm that the information submitted is accurate."];
    if (action === "save" && !consent.privacy) socialErr.privacy = ["Please accept the Privacy Policy / data processing consent."];
    if (!validateBeforeSubmit(e.currentTarget, setErrors, { skipRequired: action === "draft", extra: socialErr })) return;
    setBusy(true);
    setErrors({});
    try {
      const res = await http.post<Omit<ProfileData, "options">>("/partner/profile",
        toFormData({ ...f, social_links: socialPayload(social), action, logo: logo ?? undefined, document: doc ?? undefined,
          declaration: consent.declaration ? "1" : undefined, privacy: consent.privacy ? "1" : undefined }));
      onSaved({ ...data, ...res.data });
      setSocial(res.data.social_links ?? []);
      setLogo(null); setDoc(null); setFileKey((k) => k + 1);
      verify(); // refresh the name shown in the top bar
      await success(res.message, "Saved");
      if (action === "save") router.push(`${CONSOLE_BASE}/dashboard`); // "Save Progress" stays on the form
    } catch (ex) {
      if (ex instanceof ApiError && Object.keys(ex.errors).length) {
        setErrors(ex.errors);
        window.setTimeout(() => document.querySelector(".pt-profile .text-danger, .pt-profile .is-invalid")?.scrollIntoView({ behavior: "smooth", block: "center" }), 0);
      } else await failure(ex);
    } finally {
      setBusy(false);
    }
  }

  return (
    <div className="container-fluid ap-page pt-form">
      <section className="oh-card ar-hero compact">
        <div className="d-flex align-items-center gap-3 flex-grow-1 min-w-0">
          <span className="pt-logo">{data.profile.logo ? <img src={data.profile.logo} alt="Organisation logo" /> : <i className="bi bi-building" aria-hidden="true" />}</span>
          <div className="min-w-0">
            <h2 className="ar-hero-name">{data.profile.organisation_name}</h2>
            <div className="ar-hero-meta">
              <span><i className="bi bi-tags" /> {data.profile.partner_type}</span>
              <span><i className="bi bi-hash" /> {dash(data.account.regno)}</span>
              {data.verified && <span className="text-success"><i className="bi bi-patch-check-fill" /> Verified Partner</span>}
            </div>
          </div>
        </div>
        <div className="pt-progress" aria-label={`Profile ${data.completion}% complete`}>
          <div className="d-flex justify-content-between small"><span>Profile completion</span><b>{data.completion}%</b></div>
          <div className="progress"><div className={`progress-bar pt-w-${Math.round(data.completion / 10) * 10}`} role="progressbar" aria-valuenow={data.completion} aria-valuemin={0} aria-valuemax={100} /></div>
        </div>
      </section>
      {!data.complete && data.missing.length > 0 && (
        <div className="alert alert-warning"><i className="bi bi-info-circle me-2" />Still needed: {data.missing.map((m) => FIELD_LABELS[m] ?? m).join(", ")}. You can save your progress and finish later.</div>
      )}

      <FormCard title="Update Profile" icon="bi-building-gear">
      <form className="form-box pf-form ap-form pt-profile" noValidate onSubmit={save} {...liveCheck(setErrors)}>
        <FormErrorNote errors={errors} />
        <section className="ap-section">
          <header className="ap-section-head"><i className="bi bi-building" aria-hidden="true" /><div><h2>Organisation</h2></div></header>
          <div className="row g-3">
            <div className="col-md-6"><TextInput name="organisation_name" label="Organisation / Business Name" icon="bi-building" required maxLength={200} value={f.organisation_name} onChange={set("organisation_name")} error={err("organisation_name")} /></div>
            <div className="col-md-6"><SelectInput name="partner_type" label="Organisation Type" icon="bi-tags" required value={f.partner_type} onChange={set("partner_type")} options={data.options.partner_types.map((t) => ({ value: t, label: t }))} error={err("partner_type")} /></div>
            <div className="col-12"><TextArea name="description" label="Organisation Description" required rows={4} maxLength={3000} placeholder="What your organisation does and the kind of events you host" value={f.description} onChange={set("description")} error={err("description")} /></div>
            <div className="col-md-6"><TextInput name="website" label="Website" icon="bi-globe" type="url" maxLength={255} placeholder="https://" value={f.website} onChange={set("website")} error={err("website")} /></div>
            <div className="col-md-6"><FileInput key={`logo-${fileKey}`} name="logo" label="Organisation Logo" maxSizeMb={2} icon="bi-image" accept="image/jpeg,image/png,image/webp" onChange={(fs) => setLogo(fs[0] ?? null)} error={err("logo")} help="JPG, PNG or WebP, up to 2 MB." currentUrl={data.profile.logo} currentLabel="View current logo" /></div>
          </div>
        </section>

        <section className="ap-section">
          <header className="ap-section-head"><i className="bi bi-person-lines-fill" aria-hidden="true" /><div><h2>Contact Person</h2><p>The account holder and contact person for the organisation.</p></div></header>
          <div className="row g-3">
            <div className="col-md-6"><TextInput name="first_name" label="First Name" icon="bi-person" required maxLength={100} value={f.first_name} onChange={set("first_name")} error={err("first_name")} /></div>
            <div className="col-md-6"><TextInput name="last_name" label="Last Name" icon="bi-person" required maxLength={100} value={f.last_name} onChange={set("last_name")} error={err("last_name")} /></div>
            <div className="col-md-6"><SelectInput name="gender" label="Gender" icon="bi-gender-ambiguous" value={f.gender} onChange={set("gender")} options={data.options.genders} placeholder="Select Gender" error={err("gender")} /></div>
            <div className="col-md-6"><TextInput name="designation" label="Designation" icon="bi-briefcase" maxLength={100} value={f.designation} onChange={set("designation")} error={err("designation")} /></div>
            <div className="col-md-6"><TextInput name="contact_number" label="Contact Number" icon="bi-phone" required inputMode="numeric" maxLength={10} pattern="[6-9][0-9]{9}" title="Enter a valid 10-digit Indian mobile number." value={f.contact_number} onChange={(v) => set("contact_number")(v.replace(/\D/g, "").slice(0, 10))} error={err("contact_number")} /></div>
            <div className="col-md-6"><TextInput name="official_email" label="Official Email" icon="bi-envelope" type="email" required maxLength={191} value={f.official_email} onChange={set("official_email")} error={err("official_email")} /></div>
          </div>
        </section>

        <section className="ap-section">
          <header className="ap-section-head"><i className="bi bi-shield-lock" aria-hidden="true" /><div><h2>Login Details</h2><p>Used to sign in and for account messages.</p></div></header>
          <div className="row g-3">
            <div className="col-md-6"><TextInput name="regno" label="Registration No." icon="bi-hash" value={dash(data.account.regno)} onChange={() => undefined} disabled className="bg-input-disabled" /></div>
            <div className="col-md-6"><TextInput name="role" label="Role" icon="bi-person-gear" value={dash(data.account.role)} onChange={() => undefined} disabled className="bg-input-disabled" /></div>
            <div className="col-md-6">
              {/* Verified email / mobile are read-only (the API rejects a change as well). */}
              {data.account.email_verified
                ? <TextInput name="email" label="Login Email" type="email" icon="bi-envelope-check" required value={f.email} onChange={() => undefined} disabled className="bg-input-disabled" error={err("email")} help="Verified — cannot be changed." />
                : <TextInput name="email" label="Login Email" type="email" icon="bi-envelope" required maxLength={255} value={f.email} onChange={set("email")} error={err("email")} />}
            </div>
            <div className="col-md-6">
              {data.account.mobile_verified
                ? <TextInput name="mobile" label="Login Mobile" icon="bi-telephone" required value={f.mobile} onChange={() => undefined} disabled className="bg-input-disabled" error={err("mobile")} help="Verified — cannot be changed." />
                : <TextInput name="mobile" label="Login Mobile" icon="bi-telephone" required inputMode="numeric" maxLength={10} pattern="[6-9][0-9]{9}" title="Enter a valid 10-digit Indian mobile number." value={f.mobile} onChange={(v) => set("mobile")(v.replace(/\D/g, "").slice(0, 10))} error={err("mobile")} />}
            </div>
          </div>
        </section>

        <section className="ap-section">
          <header className="ap-section-head"><i className="bi bi-geo-alt" aria-hidden="true" /><div><h2>Registered Address</h2></div></header>
          <div className="row g-3">
            <div className="col-12"><TextArea name="address" label="Address" required rows={2} maxLength={500} value={f.address} onChange={set("address")} error={err("address")} /></div>
            <div className="col-md-6"><SelectInput name="state_id" label="State / UT" icon="bi-map" required value={f.state_id} onChange={(v) => setF((c) => ({ ...c, state_id: v, district_id: "" }))} options={toOptions(data.options.states)} placeholder="Select State / UT" disabled={locked("state_id")} help={locationHelp("state_id")} error={err("state_id")} /></div>
            <div className="col-md-6"><SelectInput name="district_id" label="District" icon="bi-geo" required value={f.district_id} onChange={set("district_id")} options={toOptions(districts)} placeholder={f.state_id ? "Select district" : "Select State / UT first"} disabled={locked("district_id") || !f.state_id} help={locationHelp("district_id")} error={err("district_id")} /></div>
            <div className="col-md-6"><TextInput name="city" label="City" icon="bi-buildings" required maxLength={100} value={f.city} onChange={set("city")} error={err("city")} /></div>
            <div className="col-md-6"><TextInput name="pincode" label="PIN Code" icon="bi-mailbox" required inputMode="numeric" maxLength={6} pattern="[1-9][0-9]{5}" title="Enter a valid 6-digit PIN code." value={f.pincode} onChange={(v) => set("pincode")(v.replace(/\D/g, "").slice(0, 6))} error={err("pincode")} /></div>
          </div>
        </section>

        <section className="ap-section">
          <header className="ap-section-head"><i className="bi bi-share" aria-hidden="true" /><div><h2>Social Media</h2><p>Optional: choose a platform, then enter your handle (e.g. @name) or the full link to your page.</p></div></header>
          <SocialLinksEditor rows={social} onChange={setSocial} errors={Object.fromEntries(Object.entries(errors).map(([k, v]) => [k, v[0]]))} />
        </section>

        <section className="ap-section">
          <header className="ap-section-head"><i className="bi bi-file-earmark-text" aria-hidden="true" /><div><h2>Supporting Document</h2><p>Registration certificate, GST / trade licence or an authorisation letter.</p></div></header>
          <div className="row g-3">
            <div className="col-md-4"><TextInput name="document_name" label="Document Name" icon="bi-card-heading" required maxLength={150} placeholder="e.g. Registration Certificate" value={f.document_name} onChange={set("document_name")} error={err("document_name")} /></div>
            <div className="col-md-4"><TextInput name="document_no" label="Document No." icon="bi-hash" required maxLength={100} pattern={String.raw`[A-Za-z0-9][A-Za-z0-9\/.\- ]*`} title="Document number can only contain letters, numbers, spaces, / . and -." placeholder="e.g. REG/2024/12345 or GSTIN" value={f.document_no} onChange={set("document_no")} error={err("document_no")} /></div>
            <div className="col-md-4"><FileInput key={`doc-${fileKey}`} name="document" label="Upload Document" required maxSizeMb={5} accept="application/pdf,image/jpeg,image/png" onChange={(fs) => setDoc(fs[0] ?? null)} error={err("document")} help="PDF, JPG or PNG, up to 5 MB. Stored privately; only your Zonal Cultural Centre / Admin can open it." currentUrl={data.profile.document} currentLabel="View current document" /></div>
          </div>
        </section>

        {/* DPDP Act 2023: separate (unbundled) declaration and consent, as on the Artist Group profile. */}
        <section className="ap-section">
          <header className="ap-section-head"><i className="bi bi-shield-check" aria-hidden="true" /><div><h2>Declaration &amp; Consent</h2></div></header>
          <div className="row g-3">
            <div className="col-12">
              <Check name="declaration" required checked={consent.declaration} onChange={(on) => setConsent((c) => ({ ...c, declaration: on }))} error={err("declaration")}>
                I confirm that the organisation information submitted is accurate and that I am authorised to submit it.
              </Check>
              <Check name="privacy" required checked={consent.privacy} onChange={(on) => setConsent((c) => ({ ...c, privacy: on }))} error={err("privacy")}>
                I consent to the processing of this personal data for registration, verification and engagement as described in the{" "}
                <a href="/content/privacy-policy" target="_blank" rel="noopener noreferrer">Privacy Policy</a>.
              </Check>
            </div>
          </div>
        </section>

        <div className="ap-actions">
          <button type="button" className="border-btn rounded-2" disabled={busy} onClick={() => { setF(initial); setSocial(initialSocial); setConsent(initialConsent); setErrors({}); }}>Reset</button>
          <button type="submit" value="draft" className="border-btn rounded-2" disabled={busy}><i className="bi bi-save me-2" />Save Progress</button>
          <button type="submit" value="save" className="cms-btn rounded-2" disabled={busy}>
            {busy ? <span className="spinner-border spinner-border-sm me-2" aria-hidden="true" /> : <i className="bi bi-check2 me-2" />}Save Profile
          </button>
        </div>
      </form>
      </FormCard>
    </div>
  );
}

// ================================================================ invite dialog

/** Send engagement requests to the given artists for one of my live opportunities. */
function InviteDialog({ artists, presetRequirement, onClose, onSent }: { artists: Pick<Artist, "id" | "name">[]; presetRequirement?: string | null; onClose: () => void; onSent: () => void }) {
  const opps = useApiData<{ items: Requirement[]; can_post: boolean }>("/partner/requirements?live=1");
  const [requirementId, setRequirementId] = useState(presetRequirement ?? "");
  const [message, setMessage] = useState("");
  const [errors, setErrors] = useState<Record<string, string[]>>({});
  const [busy, setBusy] = useState(false);
  const live = (opps.data?.items ?? []).filter((r) => r.live);

  useEffect(() => {
    const onKey = (e: KeyboardEvent) => e.key === "Escape" && !busy && onClose();
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [busy, onClose]);

  async function send(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();
    if (!validateBeforeSubmit(e.currentTarget, setErrors)) return;
    setBusy(true);
    setErrors({});
    try {
      const res = await http.post(`/partner/requirements/${requirementId}/invite`, { artist_ids: artists.map((a) => a.id), message: message || null });
      await success(res.message, "Request sent", "pending");
      onSent();
    } catch (ex) {
      if (ex instanceof ApiError && Object.keys(ex.errors).length) setErrors(ex.errors);
      else await failure(ex);
    } finally {
      setBusy(false);
    }
  }

  return (
    <>
      <div className="modal d-block" role="dialog" aria-modal="true" aria-labelledby="pt-invite-title" tabIndex={-1}>
        <div className="modal-dialog modal-dialog-centered">
          <form className="modal-content bk-dialog" onSubmit={send} noValidate {...liveCheck(setErrors)}>
            <div className="modal-header">
              <h2 className="modal-title h5" id="pt-invite-title"><i className="bi bi-send-plus me-2" />Send Engagement Request</h2>
              <button type="button" className="btn-close" aria-label="Close" onClick={onClose} disabled={busy} />
            </div>
            <div className="modal-body">
              <p className="mb-3">To: <b>{artists.map((a) => a.name).join(", ")}</b>. They are informed by email and in their dashboard, and can accept or decline.</p>
              {opps.loading ? <Loader /> : !live.length ? (
                <div className="alert alert-warning mb-0">
                  You have no published opportunity for a future event. <Link href={`${CONSOLE_BASE}/requirements/create`}>Post an opportunity</Link> first (choose &quot;Invite only&quot; for a private event).
                </div>
              ) : (
                <>
                  <SelectInput name="requirement_id" label="Opportunity" icon="bi-megaphone" required value={requirementId} onChange={setRequirementId}
                    options={live.map((r) => ({ value: String(r.id), label: `${r.title} – ${formatDate(r.event_date)}` }))} placeholder="Select opportunity" error={errors.requirement_id?.[0]} />
                  <div className="mt-3">
                    <TextArea name="message" label="Message (optional)" rows={3} maxLength={1000} placeholder="A short note about the programme" value={message} onChange={setMessage} error={errors.message?.[0]} />
                  </div>
                  {errors.artist_ids && <div className="alert alert-danger mt-3 mb-0">{errors.artist_ids[0]}</div>}
                </>
              )}
            </div>
            <div className="modal-footer">
              <button type="button" className="border-btn rounded-2 py-2 px-3" onClick={onClose} disabled={busy}>Cancel</button>
              <button type="submit" className="cms-btn rounded-2 py-2 px-3" disabled={busy || !live.length}>
                {busy && <span className="spinner-border spinner-border-sm me-2" aria-hidden="true" />}Send Request
              </button>
            </div>
          </form>
        </div>
      </div>
      <div className="modal-backdrop show" />
    </>
  );
}

async function toggleShortlist(a: Pick<Artist, "id" | "name">, on: boolean): Promise<boolean> {
  try {
    const res = on ? await http.post("/partner/shortlist", { artist_id: a.id }) : await http.delete(`/partner/shortlist/${a.id}`);
    await (on ? success(res.message, "Shortlisted!") : deleted(res.message));
    return on;
  } catch (e) {
    await failure(e);
    return !on;
  }
}

// ================================================================ search

type SearchOptions = {
  art_forms: IdName[]; sub_art_forms: (IdName & { parent_id: number })[]; states: IdName[];
  districts: (IdName & { state_id: number })[]; types: { value: string; label: string }[];
};
type SearchFilters = { search: string; type: string; art_form: string; sub_art_form: string; state_id: string; district_id: string; location: string; accreditation: string };
const NO_SEARCH: SearchFilters = { search: "", type: "", art_form: "", sub_art_form: "", state_id: "", district_id: "", location: "", accreditation: "accredited" };

/** /partner/find-artists (?requirement= preselects the opportunity for requests) */
export function ArtistSearch() {
  const requirement = useSearchParams().get("requirement");
  const [draft, setDraft] = useState<SearchFilters>(NO_SEARCH);
  const [filters, setFilters] = useState<SearchFilters>(NO_SEARCH);
  const [page, setPage] = useState(1);
  const [picked, setPicked] = useState<Record<number, string>>({});
  const [invite, setInvite] = useState<Pick<Artist, "id" | "name">[] | null>(null);
  const qs = new URLSearchParams(Object.entries({ ...filters, page: String(page) }).filter(([, v]) => v));
  const { data, error, loading, setData } = useApiData<{ items: Artist[]; meta: Meta; options: SearchOptions }>(`/partner/artists?${qs}`);
  const o = data?.options;
  const subs = (o?.sub_art_forms ?? []).filter((s) => String(s.parent_id) === draft.art_form);
  const districts = (o?.districts ?? []).filter((d) => String(d.state_id) === draft.state_id);
  const set = (k: keyof SearchFilters) => (v: string) => setDraft((c) => ({ ...c, [k]: v }));
  const pickedList = Object.entries(picked).map(([id, name]) => ({ id: Number(id), name }));

  async function shortlist(a: Artist) {
    const on = await toggleShortlist(a, !a.shortlisted);
    if (data) setData({ ...data, items: data.items.map((x) => (x.id === a.id ? { ...x, shortlisted: on } : x)) });
  }

  return (
    <div className="container-fluid ar-page ar-page-full pt-page">
      <PageBand title="Search Artists" icon="bi-search" subtitle="Find accredited artists, groups and institutes, shortlist them or send an engagement request." />
      {requirement && <div className="alert alert-info"><i className="bi bi-send-plus me-2" />Select artists and use <b>Send Request</b> to invite them to your opportunity.</div>}
      <div className="pt-filter">
        <form className="row align-items-end g-3" onSubmit={(e) => { e.preventDefault(); setFilters(draft); setPage(1); }}>
          <div className="col-lg-4 col-md-6">
            <label className="form-label fw-bold" htmlFor="pt-q">Name / Registration ID</label>
            <input id="pt-q" type="search" className="form-control" maxLength={100} value={draft.search} onChange={(e) => set("search")(e.target.value)} />
          </div>
          <div className="col-lg-4 col-md-6">
            <label className="form-label fw-bold" htmlFor="pt-type">Category</label>
            <select id="pt-type" className="form-select" value={draft.type} onChange={(e) => set("type")(e.target.value)}>
              <option value="">All – artists, groups, institutes</option>
              {o?.types.map((t) => <option key={t.value} value={t.value}>{t.label}</option>)}
            </select>
          </div>
          <div className="col-lg-4 col-md-6">
            <label className="form-label fw-bold" htmlFor="pt-acc">Accreditation</label>
            <select id="pt-acc" className="form-select" value={draft.accreditation} onChange={(e) => set("accreditation")(e.target.value)}>
              <option value="accredited">Accredited / verified only</option>
              <option value="all">Include profiles under review</option>
            </select>
          </div>
          <div className="col-lg-3 col-md-6">
            <label className="form-label fw-bold" htmlFor="pt-art">Art Form</label>
            <SearchSelect name="pt-art" className="form-select" ariaLabel="Art Form" placeholder="All" value={draft.art_form}
              onChange={(v) => setDraft((c) => ({ ...c, art_form: v, sub_art_form: "" }))} options={toOptions(o?.art_forms)} />
          </div>
          <div className="col-lg-3 col-md-6">
            <label className="form-label fw-bold" htmlFor="pt-sub">Sub Art Form</label>
            <SearchSelect name="pt-sub" className="form-select" ariaLabel="Sub Art Form" placeholder="Any" value={draft.sub_art_form}
              disabled={!subs.length} onChange={set("sub_art_form")} options={toOptions(subs)} />
          </div>
          <div className="col-lg-2 col-md-4">
            <label className="form-label fw-bold" htmlFor="pt-state">State / UT</label>
            <select id="pt-state" className="form-select" value={draft.state_id} onChange={(e) => setDraft((c) => ({ ...c, state_id: e.target.value, district_id: "" }))}>
              <option value="">All</option>
              {o?.states.map((s) => <option key={s.id} value={s.id}>{s.name}</option>)}
            </select>
          </div>
          <div className="col-lg-2 col-md-4">
            <label className="form-label fw-bold" htmlFor="pt-district">District</label>
            <select id="pt-district" className="form-select" value={draft.district_id} disabled={!draft.state_id} onChange={(e) => set("district_id")(e.target.value)}>
              <option value="">All</option>
              {districts.map((s) => <option key={s.id} value={s.id}>{s.name}</option>)}
            </select>
          </div>
          <div className="col-lg-2 col-md-4">
            <label className="form-label fw-bold" htmlFor="pt-loc">City / Location</label>
            <input id="pt-loc" type="search" className="form-control" maxLength={100} value={draft.location} onChange={(e) => set("location")(e.target.value)} />
          </div>
          <div className="col-12 d-flex flex-wrap gap-2 justify-content-end">
            <button type="button" className="border-btn rounded-2 py-2 px-3" onClick={() => { setDraft(NO_SEARCH); setFilters(NO_SEARCH); setPage(1); }}>Reset</button>
            <button type="submit" className="theme-btn rounded-2 d-inline-flex align-items-center py-2 px-3"><i className="bi bi-search me-1" />Search</button>
          </div>
        </form>
      </div>

      {pickedList.length > 0 && (
        <div className="pt-picked">
          <span><b>{pickedList.length}</b> selected</span>
          <button type="button" className="cms-btn rounded-2 py-1 px-3" onClick={() => setInvite(pickedList)}><i className="bi bi-send-plus me-1" />Send Request</button>
          <button type="button" className="border-btn rounded-2 py-1 px-3" onClick={() => setPicked({})}>Clear</button>
        </div>
      )}

      <ErrorBox message={error} />
      {loading && !data ? <Loader /> : !data?.items.length ? (
        <div className="ar-empty"><i className="bi bi-search" aria-hidden="true" /><p>No artists match these filters.</p></div>
      ) : (
        <>
          <p className="pt-found"><b>{data.meta.total.toLocaleString("en-IN")}</b> {data.meta.total === 1 ? "artist" : "artists"} found</p>
          <div className="pt-artist-grid">
            {data.items.map((a) => (
              <article key={a.id} className={`pt-artist${picked[a.id] ? " picked" : ""}`}>
                <label className="pt-pick">
                  <input type="checkbox" checked={!!picked[a.id]} onChange={(e) => setPicked((p) => { const n = { ...p }; if (e.target.checked) n[a.id] = a.name; else delete n[a.id]; return n; })} />
                  <span className="visually-hidden">Select {a.name}</span>
                </label>
                <div className="pt-artist-head">
                  <Avatar src={a.photo} icon={TYPE_ICON[a.type_key]} />
                  <div className="min-w-0">
                    <h3><Link href={`${CONSOLE_BASE}/find-artists/view?id=${a.id}${requirement ? `&requirement=${requirement}` : ""}`}>{a.name}</Link></h3>
                    <small className="text-muted">{a.type}</small>
                  </div>
                </div>
                <ul>
                  <li><i className="bi bi-geo-alt" aria-hidden="true" /> {a.location || "—"}</li>
                  <li>{a.accredited ? <span className="badge bg-success"><i className="bi bi-patch-check-fill" aria-hidden="true" /> Accredited</span> : <span className="badge bg-secondary"><i className="bi bi-hourglass-split" aria-hidden="true" /> Under review</span>}</li>
                </ul>
                <Chips names={a.art_forms} />
                <div className="d-flex gap-2 mt-auto">
                  <Link href={`${CONSOLE_BASE}/find-artists/view?id=${a.id}${requirement ? `&requirement=${requirement}` : ""}`} className="border-btn rounded-2 py-1 px-2 flex-grow-1 text-center">Profile</Link>
                  <button type="button" className={`btn btn-sm ${a.shortlisted ? "btn-warning" : "btn-outline-warning"}`} onClick={() => shortlist(a)} aria-pressed={!!a.shortlisted} title={a.shortlisted ? "Remove from shortlist" : "Shortlist"}>
                    <i className={`bi ${a.shortlisted ? "bi-star-fill" : "bi-star"}`} /><span className="visually-hidden">Shortlist</span>
                  </button>
                  <button type="button" className="btn btn-sm btn-outline-success" onClick={() => setInvite([a])} title="Send engagement request"><i className="bi bi-send-plus" /><span className="visually-hidden">Send request</span></button>
                </div>
              </article>
            ))}
          </div>
          <div className="d-flex justify-content-end mt-3">
            <Pagination current={data.meta.current_page} pages={data.meta.last_page} onPage={setPage} />
          </div>
        </>
      )}
      {invite && <InviteDialog artists={invite} presetRequirement={requirement} onClose={() => setInvite(null)} onSent={() => { setInvite(null); setPicked({}); }} />}
    </div>
  );
}

type ArtistProfileData = {
  artist: Artist & {
    about: string | null; facts: { label: string; value: string }[]; languages: string[]; links: string[];
    awards: { name: string; year: string | null; description: string | null }[];
    completed_performances: number; average_rating: number | null; ratings: number;
  };
  shortlisted: boolean; shortlist_note: string | null;
  engagements: (MatchState & { requirement_id: number; title: string; reference: string; event_date: string })[];
};

/** /partner/find-artists/view?id= */
export function PartnerArtistView() {
  const params = useSearchParams();
  const id = params.get("id");
  const requirement = params.get("requirement");
  const { data, error, loading, setData } = useApiData<ArtistProfileData>(id ? `/partner/artists/${encodeURIComponent(id)}` : null);
  const [invite, setInvite] = useState(false);
  const back = `${CONSOLE_BASE}/find-artists${requirement ? `?requirement=${requirement}` : ""}`;

  if (!id) return <div className="container-fluid ar-page pt-page"><PageBand title="Artist Profile" icon="bi-person-badge" backHref={back} /><ErrorBox message="No artist selected." /></div>;
  const a = data?.artist;
  return (
    <div className="container-fluid ar-page ar-page-full pt-page">
      <PageBand title="Artist Profile" icon="bi-person-badge" subtitle="About the artist, availability and your engagements with them." backHref={back} />
      <ErrorBox message={error} />
      {loading && !data ? <Loader /> : a && data && (
        <>
          <section className="oh-card ar-hero compact">
            <div className="d-flex align-items-center gap-3 flex-grow-1 min-w-0">
              <span className="pt-logo">{a.photo ? <img src={a.photo} alt="" /> : <i className={`bi ${TYPE_ICON[a.type_key]}`} aria-hidden="true" />}</span>
              <div className="min-w-0">
                <h2 className="ar-hero-name">{a.name}</h2>
                <div className="ar-hero-meta">
                  <span><i className="bi bi-person-badge" /> {a.type}</span>
                  <span><i className="bi bi-hash" /> {dash(a.regno)}</span>
                  <span><i className="bi bi-geo-alt" /> {a.location || "—"}</span>
                  {a.accredited ? <span className="text-success"><i className="bi bi-patch-check-fill" /> Accredited</span> : <span><i className="bi bi-hourglass-split" /> Under review</span>}
                </div>
              </div>
            </div>
            <div className="d-flex flex-wrap gap-2">
              <button type="button" className={`btn rounded-2 ${data.shortlisted ? "btn-warning" : "btn-outline-warning"}`}
                onClick={async () => setData({ ...data, shortlisted: await toggleShortlist(a, !data.shortlisted) })}>
                <i className={`bi ${data.shortlisted ? "bi-star-fill" : "bi-star"} me-1`} />{data.shortlisted ? "Shortlisted" : "Shortlist"}
              </button>
              <button type="button" className="cms-btn rounded-2 py-2 px-3" onClick={() => setInvite(true)}><i className="bi bi-send-plus me-1" />Send Engagement Request</button>
            </div>
          </section>

          <div className="ar-kpis">
            <Kpi icon="bi-flag" label="Completed Performances" value={a.completed_performances} tone="ok" />
            <Kpi icon="bi-star" label={a.average_rating ? `Average rating ${a.average_rating}/5` : "No ratings yet"} value={a.ratings} />
            <Kpi icon="bi-send-check" label="Your Engagements" value={data.engagements.length} />
          </div>

          <div className="row g-3">
            <div className="col-lg-8">
              <Panel icon="bi-person-lines-fill" title="About">
                {a.about ? <p className="bk-pre mb-3">{a.about}</p> : <p className="text-muted">No description yet.</p>}
                <dl className="ar-dl">
                  <div><dt>Art Forms</dt><dd><Chips names={a.art_forms} max={Infinity} /></dd></div>
                  <div><dt>Languages</dt><dd><Chips names={a.languages} max={Infinity} /></dd></div>
                  {a.facts.map((f) => <div key={f.label}><dt>{f.label}</dt><dd>{f.value}</dd></div>)}
                </dl>
              </Panel>
              {a.links.length > 0 && (
                <Panel icon="bi-collection-play" title="Portfolio">
                  <ul className="pt-links">{a.links.map((l) => <li key={l}><a href={l} target="_blank" rel="noopener noreferrer"><i className="bi bi-box-arrow-up-right me-1" />{l}</a></li>)}</ul>
                </Panel>
              )}
              {a.awards.length > 0 && (
                <Panel icon="bi-award" title="Awards & Recognition">
                  <ul className="pt-list">{a.awards.map((w, i) => <li key={i}><b>{w.name}</b><span>{[w.year, w.description].filter(Boolean).join(" · ")}</span></li>)}</ul>
                </Panel>
              )}
              <Panel icon="bi-clock-history" title="Your Engagements">
                {!data.engagements.length ? <p className="small text-muted mb-0">None yet.</p> : (
                  <ul className="pt-list">
                    {data.engagements.map((e) => (
                      <li key={e.match_id}>
                        <Link href={`${CONSOLE_BASE}/requirements/view?id=${e.requirement_id}`}><b>{e.title}</b></Link>
                        <span>{formatDate(e.event_date)} · {e.booking_status ? <span className={`badge ${BOOKING_BADGE[e.booking_status]}`}>{e.booking_label}</span> : <span className={`badge ${INTEREST_BADGE[e.interest]}`}>{e.interest_label}</span>}</span>
                      </li>
                    ))}
                  </ul>
                )}
              </Panel>
            </div>
            <div className="col-lg-4">
              <AvailabilityCalendar artistId={a.id} />
              <Panel icon="bi-telephone" title="Contact">
                {a.mobile || a.email ? (
                  <div className="bk-contact">
                    {a.mobile && <a href={`tel:+91${a.mobile}`}><i className="bi bi-telephone" aria-hidden="true" /> {a.mobile}</a>}
                    {a.email && <a href={`mailto:${a.email}`}><i className="bi bi-envelope" aria-hidden="true" /> {a.email}</a>}
                  </div>
                ) : <p className="small text-muted mb-0">Contact details are shared once the artist accepts one of your engagement requests.</p>}
              </Panel>
            </div>
          </div>
          {invite && <InviteDialog artists={[a]} presetRequirement={requirement} onClose={() => setInvite(false)} onSent={() => setInvite(false)} />}
        </>
      )}
    </div>
  );
}

/** /partner/shortlist */
export function Shortlist() {
  const { data, error, loading, setData } = useApiData<{ items: (Artist & { note: string | null; shortlisted_at: string })[] }>("/partner/shortlist");
  const [picked, setPicked] = useState<number[]>([]);
  const [invite, setInvite] = useState<Pick<Artist, "id" | "name">[] | null>(null);

  async function remove(a: Artist) {
    if (!(await toggleShortlist(a, false)) && data) {
      setData({ items: data.items.filter((x) => x.id !== a.id) });
      setPicked((p) => p.filter((x) => x !== a.id));
    }
  }

  return (
    <div className="container-fluid ar-page ar-page-full pt-page">
      <PageBand title="Shortlisted Artists" icon="bi-star" subtitle="Select several artists to send them an engagement request together.">
        <button type="button" className="pt-band-btn" disabled={!picked.length}
          onClick={() => setInvite((data?.items ?? []).filter((a) => picked.includes(a.id)))}><i className="bi bi-send-plus" aria-hidden="true" />Send Request ({picked.length})</button>
        <Link href={`${CONSOLE_BASE}/find-artists`} className="pf-shell-back"><i className="bi bi-search" aria-hidden="true" /> Search Artists</Link>
      </PageBand>
      <ErrorBox message={error} />
      {loading && !data ? <Loader /> : !data?.items.length ? (
        <div className="ar-empty"><i className="bi bi-star" aria-hidden="true" /><p>No shortlisted artists yet. Use the star on an artist in Search Artists.</p></div>
      ) : (
        <div className="table-responsive">
          <table className="table table-bordered table-data align-middle">
            <thead><tr><th className="bk-col-sno"><span className="visually-hidden">Select</span></th><th>Artist</th><th>Art Forms</th><th>Location</th><th>Shortlisted</th><th className="bk-col-action">Action</th></tr></thead>
            <tbody>
              {data.items.map((a) => (
                <tr key={a.id}>
                  <td><input type="checkbox" className="form-check-input" aria-label={`Select ${a.name}`} checked={picked.includes(a.id)} onChange={(e) => setPicked((p) => (e.target.checked ? [...p, a.id] : p.filter((x) => x !== a.id)))} /></td>
                  <td>
                    <div className="d-flex align-items-center gap-2">
                      <Avatar src={a.photo} icon={TYPE_ICON[a.type_key]} />
                      <div><Link href={`${CONSOLE_BASE}/find-artists/view?id=${a.id}`}><b>{a.name}</b></Link><small className="d-block text-muted">{a.type}{a.note ? ` · ${a.note}` : ""}</small></div>
                    </div>
                  </td>
                  <td><Chips names={a.art_forms} /></td>
                  <td className="small">{a.location || "—"}</td>
                  <td className="small">{formatDate(a.shortlisted_at)}</td>
                  <td className="text-nowrap">
                    <button type="button" className="btn btn-sm btn-outline-success me-1" title="Send engagement request" onClick={() => setInvite([a])}><i className="bi bi-send-plus" /><span className="visually-hidden">Send request</span></button>
                    <button type="button" className="btn btn-sm btn-outline-danger" title="Remove" onClick={() => remove(a)}><i className="bi bi-trash" /><span className="visually-hidden">Remove</span></button>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}
      {invite && <InviteDialog artists={invite} onClose={() => setInvite(null)} onSent={() => { setInvite(null); setPicked([]); }} />}
    </div>
  );
}

// ================================================================ engagements / bookings

type EngRow = MatchState & {
  requirement_id: number; title: string; reference: string; event_date: string; requirement_status?: string; venue?: string; media_count?: number;
  artist: (Pick<Artist, "id" | "name" | "type" | "regno" | "location" | "art_forms" | "photo"> & { email?: string; mobile?: string }) | null;
};

function ArtistCell({ a }: { a: EngRow["artist"] }) {
  if (!a) return <>—</>;
  return (
    <div className="d-flex align-items-center gap-2">
      <Avatar src={a.photo} />
      <div className="min-w-0">
        <Link href={`${CONSOLE_BASE}/find-artists/view?id=${a.id}`}><b>{a.name}</b></Link>
        <small className="d-block text-muted">{a.type}</small>
        {a.mobile && <a href={`tel:+91${a.mobile}`} className="small d-block"><i className="bi bi-telephone me-1" />{a.mobile}</a>}
      </div>
    </div>
  );
}

/** /partner/engagements */
export function EngagementList() {
  // ?status= / ?source= preselect the filters (links from the dashboard).
  const params = useSearchParams();
  const [status, setStatus] = useState(() => pick(params.get("status"), ["all", "awaiting", "accepted", "declined", "booked"] as const));
  const [source, setSource] = useState<string>(() => pick(params.get("source"), ["invited", "matched", "all"] as const));
  const [requirementId, setRequirementId] = useState("");
  const [page, setPage] = useState(1);
  const qs = new URLSearchParams(Object.entries({ status, source, requirement_id: requirementId, page: String(page) }).filter(([, v]) => v));
  const { data, error, loading } = useApiData<{ items: EngRow[]; meta: Meta; counts: Record<string, number>; opportunities: { id: number; title: string; reference: string }[] }>(`/partner/engagements?${qs}`);

  return (
    <div className="container-fluid ar-page ar-page-full pt-page">
      <PageBand title="Engagement Requests" icon="bi-send-check" subtitle="Requests you sent and responses from artists, across all your opportunities." />
      <div className="d-flex flex-wrap justify-content-between align-items-end gap-2 mb-3">
        <StatusTabs tabs={[["all", "All"], ["awaiting", "Awaiting Reply"], ["accepted", "Accepted"], ["declined", "Declined"], ["booked", "Booked"]]} active={status} counts={data?.counts as Partial<Record<typeof status, number>>} onChange={(k) => { setStatus(k); setPage(1); }} />
        <div className="d-flex flex-nowrap gap-2 pt-eng-filters">
          <select className="form-select w-auto" aria-label="Request type" value={source} onChange={(e) => { setSource(e.target.value); setPage(1); }}>
            <option value="invited">Requests I sent</option>
            <option value="matched">Matched (public) responses</option>
            <option value="all">Everything</option>
          </select>
          <select className="form-select w-auto" aria-label="Opportunity" value={requirementId} onChange={(e) => { setRequirementId(e.target.value); setPage(1); }}>
            <option value="">All opportunities</option>
            {data?.opportunities.map((o) => <option key={o.id} value={o.id}>{o.title} ({o.reference})</option>)}
          </select>
        </div>
      </div>
      <ErrorBox message={error} />
      {loading && !data ? <Loader /> : !data?.items.length ? (
        <div className="ar-empty"><i className="bi bi-inbox" aria-hidden="true" /><p>No engagement requests or responses here yet.</p></div>
      ) : (
        <>
          <div className="table-responsive">
            <table className="table table-bordered table-data align-middle">
              <thead><tr><th>Artist</th><th>Opportunity</th><th>Sent / Matched</th><th>Response</th><th>Booking</th><th className="bk-col-view">View</th></tr></thead>
              <tbody>
                {data.items.map((m) => (
                  <tr key={m.match_id}>
                    <td><ArtistCell a={m.artist} /></td>
                    <td><Link href={`${CONSOLE_BASE}/requirements/view?id=${m.requirement_id}`} className="pt-title d-block">{m.title}</Link><small className="text-muted">{m.reference} · {formatDate(m.event_date)}</small></td>
                    <td className="small">{m.invited ? `Request ${formatDate(m.invited_at)}` : "Matched"}</td>
                    <td><span className={`badge ${INTEREST_BADGE[m.interest]}`}>{m.interest_label}</span>{m.interest_note && <small className="d-block text-muted mt-1">“{m.interest_note}”</small>}</td>
                    <td>{m.booking_status ? <span className={`badge ${BOOKING_BADGE[m.booking_status]}`}>{m.booking_label}</span> : "—"}</td>
                    <td><Link href={`${CONSOLE_BASE}/requirements/view?id=${m.requirement_id}`} className="btn btn-sm btn-outline-info" title="Open opportunity"><i className="bi bi-eye" /><span className="visually-hidden">Open opportunity</span></Link></td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
          <div className="d-flex justify-content-end mt-3"><Pagination current={data.meta.current_page} pages={data.meta.last_page} onPage={setPage} /></div>
        </>
      )}
    </div>
  );
}

/** /partner/partner-bookings */
export function PartnerBookings() {
  const params = useSearchParams();
  const [status, setStatus] = useState(() => pick(params.get("status"), ["all", "confirmed", "completed", "not_performed", "cancelled"] as const));
  const [page, setPage] = useState(1);
  const { data, error, loading } = useApiData<{ items: EngRow[]; meta: Meta; counts: Record<string, number> }>(`/partner/bookings?status=${status}&page=${page}`);

  return (
    <div className="container-fluid ar-page ar-page-full pt-page">
      <PageBand title="Bookings & Engagement History" icon="bi-calendar2-check" subtitle="Open an opportunity to mark a booking completed, give feedback or add event photos and videos." />
      <div className="mb-3">
        <StatusTabs tabs={[["all", "All"], ["confirmed", "Confirmed"], ["completed", "Completed"], ["not_performed", "Not Performed"], ["cancelled", "Cancelled"]]} active={status} counts={data?.counts as Partial<Record<typeof status, number>>} onChange={(k) => { setStatus(k); setPage(1); }} />
      </div>
      <ErrorBox message={error} />
      {loading && !data ? <Loader /> : !data?.items.length ? (
        <div className="ar-empty"><i className="bi bi-calendar2-x" aria-hidden="true" /><p>No bookings here yet.</p></div>
      ) : (
        <>
          <div className="table-responsive">
            <table className="table table-bordered table-data align-middle">
              <thead><tr><th>Artist</th><th>Event</th><th>Confirmed</th><th>Status</th><th>Feedback</th><th>Media</th><th className="bk-col-view">View</th></tr></thead>
              <tbody>
                {data.items.map((m) => (
                  <tr key={m.match_id}>
                    <td><ArtistCell a={m.artist} /></td>
                    <td><Link href={`${CONSOLE_BASE}/requirements/view?id=${m.requirement_id}`} className="pt-title d-block">{m.title}</Link><small className="text-muted">{formatDate(m.event_date)}{m.venue ? ` · ${m.venue}` : ""}</small></td>
                    <td className="small">{m.confirmed_via_label ?? "—"}<br />{formatDate(m.confirmed_on)}{m.agreed_fee && <span className="d-block text-muted">{m.agreed_fee}</span>}</td>
                    <td>{m.booking_status && <span className={`badge ${BOOKING_BADGE[m.booking_status]}`}>{m.booking_label}</span>}</td>
                    <td>{m.rating ? <Stars value={m.rating} /> : m.feedback_open && !m.feedback_at ? <Link href={`${CONSOLE_BASE}/requirements/view?id=${m.requirement_id}`} className="small text-danger"><i className="bi bi-star me-1" />Give feedback{m.booking_status === "confirmed" && m.feedback_due ? ` by ${formatDate(m.feedback_due)}` : ""}</Link> : "—"}</td>
                    <td className="small">{m.media_count ? `${m.media_count} item(s)` : "—"}</td>
                    <td><Link href={`${CONSOLE_BASE}/requirements/view?id=${m.requirement_id}`} className="btn btn-sm btn-outline-info" title="Open opportunity"><i className="bi bi-eye" /><span className="visually-hidden">Open opportunity</span></Link></td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
          <div className="d-flex justify-content-end mt-3"><Pagination current={data.meta.current_page} pages={data.meta.last_page} onPage={setPage} /></div>
        </>
      )}
    </div>
  );
}

// ================================================================ bar list (also admin reports)

export function BarList({ rows, total }: { rows: { name: string | null; value: number }[]; total?: number }) {
  const max = Math.max(1, ...rows.map((r) => r.value));
  if (!rows.length) return <p className="oh-empty">No data yet.</p>;
  return (
    <ul className="pt-bars">
      {rows.map((r, i) => (
        <li key={`${r.name}-${i}`}>
          <span className="pt-bar-label">{r.name ?? "Not given"}</span>
          <span className="pt-bar-track"><span className={`pt-bar-fill pt-w-${Math.max(10, Math.round((r.value / max) * 10) * 10)}`} /></span>
          <b>{r.value.toLocaleString("en-IN")}{total ? <small className="text-muted"> ({Math.round((r.value / Math.max(total, 1)) * 100)}%)</small> : null}</b>
        </li>
      ))}
    </ul>
  );
}
