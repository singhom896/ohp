"use client";

// Console dashboard (Opportunity Hub design). Every figure comes from
// GET /api/console/dashboard (Laravel ConsoleController::dashboard): artist
// registrations, approvals, events and recent activity, scoped to the Nodal
// Agency's country where applicable. Artist accounts get the welcome banner
// and their modules only.
import Link from "next/link";
import { useConsole } from "@/context/ConsoleContext";
import { useApiData } from "../crud/useApi";
import { ErrorBox, Loader } from "../ui/PageHeader";
import { ArtistStatusBadge, AttemptsNotice, CompleteProfileNotice, type Attempts } from "../ui/ArtistStatus";
import { useState } from "react";
import { CONSOLE_BASE } from "@/lib/console-base";
import { SITE_NAME } from "@/lib/site";

type TrendRow = { month: string; individual: number; group: number; institution: number; total: number };
type Activity = { at: string; kind: "approved" | "rejected" | "registered" | "event"; title: string; name: string; meta: string | null };
type UpcomingEvent = { id: number; title: string; organised_by: string | null; location: string | null; event_date: string; status: string };
export type DashboardData = {
  agency_name: string;
  role_name: string | null;
  is_nodal_agency: boolean;
  country: { id: number; name: string } | null;
  modules: { id: number; name: string; url: string; icon: string }[];
  /** Zonal Cultural Centre officials (role 8): their ZCC, member States / UTs and review queue. */
  zcc?: null | {
    linked: boolean;
    code?: string; name?: string; headquarters?: string; contact_person?: string | null;
    /** Photo of the centre's building (ZCC master). */
    building_photo?: string | null;
    states?: string[]; pending_review?: number; pending_updates?: number;
  };
  /** Profile update requests sent by artists / received for review. */
  update_requests?: { received: number; pending: number; approved: number; rejected: number };
  /** Registrations by primary art form, largest first. */
  by_art_form?: { name: string; count: number }[];
  stats: null | {
    total: number;
    pending: number;
    approved: number;
    rejected: number;
    changes_requested?: number;
    approval_rate: number | null;
    total_change: number | null;
    events: number;
    upcoming_events: number;
    events_change: number | null;
  };
  by_type?: { individual: number; group: number; institution: number };
  trend?: TrendRow[];
  recent_activity?: Activity[];
  upcoming_events?: UpcomingEvent[] | null;
  /** Artist / Group / Organisation accounts. */
  artist_summary?: {
    /** Profile photograph (group photo / organisation logo), null until uploaded. */
    photo?: string | null;
    regno: string | null; type: string | null; verified_status: number; profile_completed: boolean;
    /** ZCC of the artist's State / UT ("Under review at ..."). */
    zcc_name?: string | null;
    attempts?: Attempts;
    open_opportunities: number; pending_requests: number; confirmed: number; completed: number; saved: number;
    unread_notifications: number; members: number | null;
    upcoming: { id: number; title: string; event_date: string; venue: string }[];
  };
};

// Same palette as the design mock-up (styles/console/theme.css --oh-*).
const COLORS = { individual: "#01347c", group: "#02a8b0", institution: "#fe8902", total: "#9838eb" };
const MONTHS = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];
export const fmt = (n: number) => n.toLocaleString("en-IN");
export const monthLabel = (ym: string) => `${MONTHS.at(Number(ym.slice(5, 7)) - 1)} ${ym.slice(0, 4)}`;

export default function Dashboard() {
  const { data, error, loading } = useApiData<DashboardData>("/console/dashboard");

  if (loading && !data) return <Loader />;
  if (!data) return <ErrorBox message={error ?? "Unable to load the dashboard."} />;

  return <DashboardView data={data} />;
}

export function DashboardView({ data }: { data: DashboardData }) {
  return (
    <div className="oh-dash">
      <Welcome data={data} />
      {data.zcc && <ZccPanel zcc={data.zcc} />}
      {data.stats ? <AdminDashboard data={data} /> : (
        <>
          {data.artist_summary && <ArtistSummary s={data.artist_summary} />}
          <ModulesGrid modules={data.modules} summary={data.artist_summary} />
        </>
      )}
    </div>
  );
}

/** Artist / Group / Organisation: registration, opportunities and performances at a glance. */
function ArtistSummary({ s }: { s: NonNullable<DashboardData["artist_summary"]> }) {
  const { href, can } = useConsole();
  const tile = (icon: string, tone: string, label: string, value: number, url: string) => {
    const body = (
      <>
        <i className={`bi ${icon} oh-kpi-icon`} aria-hidden="true" />
        <div>
          <div className="oh-kpi-label">{label}</div>
          <div className="oh-kpi-value">{fmt(value)}</div>
        </div>
        <i className={`bi ${icon} oh-kpi-ghost`} aria-hidden="true" />
      </>
    );
    return can(url) ? <Link key={label} href={href(url)} className={`oh-kpi ${tone}`}>{body}</Link> : <div key={label} className={`oh-kpi ${tone}`}>{body}</div>;
  };
  return (
    <>
      {/* The ZCC reviews a registration only once the profile is complete. */}
      {!s.profile_completed && s.verified_status !== 1 && <CompleteProfileNotice zccName={s.zcc_name} href={`${CONSOLE_BASE}/profile`} />}
      {s.verified_status === 2 && <AttemptsNotice a={s.attempts} />}
      <section className="oh-card oh-panel" aria-label="Registration">
        <div className="d-flex flex-wrap align-items-center gap-3">
          <span><b>{s.type}</b> · Registration ID <b>{s.regno ?? "—"}</b></span>
          <ArtistStatusBadge verifiedStatus={s.verified_status} profileCompleted={s.profile_completed} zccName={s.zcc_name} />
          {!s.profile_completed && can("/application") && <Link href={href("/application")} className="ms-auto">Complete your profile →</Link>}
          {can("/registration-card") && <Link href={href("/registration-card")} className={s.profile_completed ? "ms-auto" : ""}>Digital Registration Card →</Link>}
        </div>
      </section>
      <section className="oh-kpis" aria-label="Opportunities and performances">
        {tile("bi-search", "kpi-peach", "Open Opportunities", s.open_opportunities, "/opportunities")}
        {tile("bi-envelope-open", "kpi-mint", "Booking Requests", s.pending_requests, "/booking-requests")}
        {tile("bi-calendar2-check", "kpi-sky", "Confirmed Performances", s.confirmed, "/performances")}
        {tile("bi-flag", "kpi-lilac", "Completed", s.completed, "/engagement-history")}
      </section>
      {s.upcoming.length > 0 && (
        <section className="oh-card oh-panel" aria-labelledby="up-perf">
          <div className="oh-panel-head"><h2 id="up-perf"><i className="bi bi-calendar3" aria-hidden="true" /> Upcoming Performances</h2></div>
          <ul className="oh-activity">
            {s.upcoming.map((u) => (
              <li key={u.id}>
                <span className="oh-act-icon act-event" aria-hidden="true"><i className="bi bi-music-note-beamed" /></span>
                <div><div className="oh-act-title"><Link href={`${href("/opportunities")}/view?id=${u.id}`}><b>{u.title}</b></Link></div><div className="oh-act-meta">{u.venue}</div></div>
                <time className="oh-act-time" dateTime={u.event_date}>{u.event_date.split("-").reverse().join("-")}</time>
              </li>
            ))}
          </ul>
        </section>
      )}
    </>
  );
}

/** ZCC dashboard: the centre, its member States / UTs and what is waiting for review. */
function ZccPanel({ zcc }: { zcc: NonNullable<DashboardData["zcc"]> }) {
  const { href, can } = useConsole();
  if (!zcc.linked) {
    return (
      <div className="alert alert-warning">
        <i className="bi bi-exclamation-triangle me-2" aria-hidden="true" />
        Your account is not linked to a Zonal Cultural Centre, so no artists are shown. Please contact the administrator.
      </div>
    );
  }
  const artists = can("/artist", "view") ? href("/artist") : null;
  const updates = can("/profile-updates", "view") ? href("/profile-updates") : null;
  return (
    <section className="oh-card p-3 mb-3" aria-label="Zonal Cultural Centre">
      <div className="d-flex flex-wrap justify-content-between align-items-start gap-3">
        {zcc.building_photo && (
          // eslint-disable-next-line @next/next/no-img-element -- served by the Laravel host
          <img className="oh-zcc-building" src={zcc.building_photo} alt={`Building of the ${zcc.name}`} />
        )}
        <div className="flex-grow-1">
          <h2 className="h5 fw-bold mb-2"><i className="bi bi-bank me-2" aria-hidden="true" />{zcc.name} ({zcc.code}), {zcc.headquarters}</h2>
          <div className="d-flex flex-wrap gap-1">
            {(zcc.states ?? []).map((s) => <span key={s} className="badge bg-light text-dark border">{s}</span>)}
          </div>
        </div>
        <div className="d-flex flex-wrap gap-2">
          {artists && (
            <Link href={`${artists}?registration_status=0`} className="btn btn-warning">
              <i className="bi bi-clipboard-check me-1" aria-hidden="true" />Registrations to review <span className="badge bg-dark ms-1">{fmt(zcc.pending_review ?? 0)}</span>
            </Link>
          )}
          {updates && (
            <Link href={updates} className="btn btn-outline-primary">
              <i className="bi bi-arrow-repeat me-1" aria-hidden="true" />Profile update requests <span className="badge bg-primary ms-1">{fmt(zcc.pending_updates ?? 0)}</span>
            </Link>
          )}
        </div>
      </div>
    </section>
  );
}

function Welcome({ data }: { data: DashboardData }) {
  const subtitle = data.zcc?.linked
    ? `${data.zcc.code} · review, verify and manage the artists of your member States / UTs.`
    : data.is_nodal_agency
    ? "ZCC Nodal Officer · artist scrutiny, accreditation, events and engagement reports."
    : data.stats
      ? `Manage artists, engagement partners, events and content on the ${SITE_NAME} Portal.`
      : `Manage your profile, opportunities, booking requests and performances on the ${SITE_NAME} Portal.`;
  return (
    <section className="oh-card oh-welcome" aria-label="Welcome">
      {/* The artwork is the section's CSS background (theme.css .oh-welcome::after). */}
      <div className="oh-welcome-text">
        <h1>Welcome, {data.agency_name}</h1>
        <p>{subtitle}</p>
      </div>
      {data.artist_summary && (
        // Artists: their profile photograph (or a prompt to add one), with a green check once approved.
        <span className="oh-welcome-avatar">
          {data.artist_summary.photo ? (
            // eslint-disable-next-line @next/next/no-img-element -- served by the Laravel host
            <img className="oh-welcome-photo" src={data.artist_summary.photo} alt={`Profile photograph of ${data.agency_name}`} />
          ) : (
            <Link href={`${CONSOLE_BASE}/profile`} className="oh-welcome-photo oh-welcome-photo--empty" title="Add your profile photograph">
              <i className="bi bi-person" aria-hidden="true" />
              <span>Add photo</span>
            </Link>
          )}
          {/* Verified: green tick. Under review: watch. Incomplete: blinking black. */}
          {data.artist_summary.verified_status === 1 ? (
            <span className="oh-welcome-verified" title="Verified by the ZCC">
              <i className="bi bi-check-lg" aria-hidden="true" />
              <span className="visually-hidden">Verified by the ZCC</span>
            </span>
          ) : !data.artist_summary.profile_completed ? (
            <span className="oh-welcome-verified is-incomplete" title="Profile incomplete">
              <i className="bi bi-exclamation-lg" aria-hidden="true" />
              <span className="visually-hidden">Profile incomplete</span>
            </span>
          ) : data.artist_summary.verified_status === 0 ? (
            <span className="oh-welcome-verified is-review" title="Not verified yet: under review at the ZCC">
              <i className="bi bi-stopwatch" aria-hidden="true" />
              <span className="visually-hidden">Under review at the ZCC</span>
            </span>
          ) : null}
        </span>
      )}
    </section>
  );
}

function AdminDashboard({ data }: { data: DashboardData }) {
  const { href, can } = useConsole();
  const s = data.stats!;
  const artistsHref = can("/artist", "view") ? href("/artist") : null;
  const eventsHref = can("/event", "view") ? href("/event") : null;
  const updatesHref = can("/profile-updates", "view") ? href("/profile-updates") : null;
  const ur = data.update_requests ?? { received: 0, pending: 0, approved: 0, rejected: 0 };
  const byStatus = (n: number) => (artistsHref ? `${artistsHref}?registration_status=${n}` : null);
  const pendingShare = s.total ? Math.round((s.pending / s.total) * 100) : 0;

  return (
    <>
      {/* 8 tiles: registrations by status, then profile update requests from artists. */}
      <section className="oh-kpis oh-kpis-8" aria-label="Key figures">
        <Kpi tone="kpi-peach" icon="bi-people" label="Total Registrations" value={s.total} href={artistsHref} />
        <Kpi tone="kpi-amber" icon="bi-hourglass-split" label="Under Verification" value={s.pending} href={byStatus(0)}>
          <div className="oh-kpi-progress" role="progressbar" aria-label="Registrations awaiting review" aria-valuenow={pendingShare} aria-valuemin={0} aria-valuemax={100}>
            <span style={{ width: `${Math.max(pendingShare, s.pending ? 6 : 0)}%` }} />
          </div>
          <div className="oh-kpi-foot">{pendingShare}% awaiting review</div>
        </Kpi>
        <Kpi tone="kpi-green" icon="bi-patch-check-fill" label="Verified Artists" value={s.approved} href={byStatus(1)} />
        <Kpi tone="kpi-rose" icon="bi-x-octagon" label="Not Verified" value={s.rejected} href={byStatus(2)} />
        <Kpi tone="kpi-sky" icon="bi-pencil-square" label="Changes Requested" value={s.changes_requested ?? 0} href={byStatus(3)} />
        <Kpi tone="kpi-lilac" icon="bi-inbox" label="Update Requests Received" value={ur.received} href={updatesHref ? `${updatesHref}?status=all` : null}>
          <div className="oh-kpi-foot">sent by artists</div>
        </Kpi>
        <Kpi tone="kpi-mint" icon="bi-arrow-repeat" label="Update Requests Pending" value={ur.pending} href={updatesHref ? `${updatesHref}?status=submitted` : null} />
        <Kpi tone="kpi-teal" icon="bi-check2-circle" label="Update Requests Verified" value={ur.approved} href={updatesHref ? `${updatesHref}?status=approved` : null}>
          <div className="oh-kpi-foot">{fmt(ur.rejected)} rejected</div>
        </Kpi>
      </section>

      <div className="oh-row-2">
        <section className="oh-card oh-panel" aria-labelledby="trend-title">
          <div className="oh-panel-head">
            <h2 id="trend-title"><i className="bi bi-bar-chart-fill" aria-hidden="true" /> Registrations Trend</h2>
            <span className="oh-chip-select">Last 6 Months <i className="bi bi-chevron-down" aria-hidden="true" /></span>
          </div>
          <TrendChart rows={data.trend ?? []} />
          <div className="oh-legend">
            <span><i className="oh-swatch" style={{ background: COLORS.individual }} /> Individual Artist</span>
            <span><i className="oh-swatch" style={{ background: COLORS.group }} /> Artist Group</span>
            <span><i className="oh-swatch" style={{ background: COLORS.institution }} /> Organisation</span>
            <span><i className="oh-swatch line" style={{ background: COLORS.total }} /> Total Registrations</span>
          </div>
        </section>

        <RegistrationsDonut data={data} />
      </div>

      <div className="oh-row-2 oh-wide-left">
        <section className="oh-card oh-panel" aria-labelledby="activity-title">
          <div className="oh-panel-head">
            <h2 id="activity-title"><i className="bi bi-clock-history" aria-hidden="true" /> Recent Activity</h2>
            {artistsHref && <Link href={artistsHref} className="oh-viewall">View All <i className="bi bi-arrow-right" /></Link>}
          </div>
          <RecentActivity items={data.recent_activity ?? []} />
        </section>

        {data.upcoming_events && (
          <section className="oh-card oh-panel" aria-labelledby="upcoming-title">
            <div className="oh-panel-head">
              <h2 id="upcoming-title"><i className="bi bi-calendar3" aria-hidden="true" /> Upcoming Events</h2>
              {eventsHref && <Link href={eventsHref} className="oh-viewall">View All <i className="bi bi-arrow-right" /></Link>}
            </div>
            <UpcomingTable rows={data.upcoming_events} previewBase={eventsHref} />
          </section>
        )}
      </div>
    </>
  );
}

export function Kpi({ tone, icon, label, value, href, children }: { tone: string; icon: string; label: string; value: number; href: string | null; children?: React.ReactNode }) {
  const body = (
    <>
      <i className={`bi ${icon} oh-kpi-icon`} aria-hidden="true" />
      <div className="flex-grow-1 min-w-0">
        <div className="oh-kpi-label">{label}</div>
        <div className="oh-kpi-value">{fmt(value)}</div>
        {children}
      </div>
      <i className={`bi ${icon} oh-kpi-ghost`} aria-hidden="true" />
    </>
  );
  return href ? <Link href={href} className={`oh-kpi ${tone}`}>{body}</Link> : <div className={`oh-kpi ${tone}`}>{body}</div>;
}

// ---- Charts (plain SVG) ---------------------------------------------------

export function niceMax(v: number): number {
  if (v <= 5) return 5;
  const pow = 10 ** Math.floor(Math.log10(v));
  const step = [1, 2, 2.5, 5, 10].map((m) => m * pow).find((s) => s * 5 >= v) ?? 10 * pow;
  return step * 5;
}

/**
 * As in the design: per month one bar of Individual (navy) stacked on Artist
 * Group (teal), with Organisation (orange) beside it; the line is that month's
 * total of all three.
 */
function TrendChart({ rows }: { rows: TrendRow[] }) {
  if (!rows.length) return <p className="oh-empty">No registrations yet.</p>;
  const W = 640, H = 190, L = 46, R = 10, T = 22, B = 22;
  const totals = rows.map((r) => r.total);
  const max = niceMax(Math.max(...totals));
  const plotW = W - L - R, plotH = H - T - B;
  const band = plotW / rows.length;
  const y = (v: number) => T + plotH - (v / max) * plotH;
  const h = (v: number) => Math.max(0, (v / max) * plotH);
  const bw = Math.min(34, band * 0.36);
  const ow = bw * 0.82;
  const ticks = [0, 1, 2, 3, 4, 5].map((i) => (max / 5) * i);
  const cx = (i: number) => L + band * i + band / 2;
  const base = y(0);

  return (
    <div className="oh-chart">
      <svg viewBox={`0 0 ${W} ${H}`} role="img" aria-label="New registrations per month by category, with the monthly total">
        {ticks.map((t) => (
          <g key={t}>
            <line x1={L} x2={W - R} y1={y(t)} y2={y(t)} stroke="#ebe6df" />
            <text x={L - 8} y={y(t) + 4} textAnchor="end" fontSize="11" fill="#14213d">{fmt(Math.round(t))}</text>
          </g>
        ))}
        {rows.map((r, i) => {
          const x0 = cx(i) - (bw + ow) / 2;
          return (
            <g key={r.month}>
              <rect x={x0} y={base - h(r.group)} width={bw} height={h(r.group)} fill={COLORS.group}>
                <title>{`${monthLabel(r.month)} · Artist Group: ${fmt(r.group)}`}</title>
              </rect>
              <rect x={x0} y={base - h(r.group) - h(r.individual)} width={bw} height={h(r.individual)} fill={COLORS.individual}>
                <title>{`${monthLabel(r.month)} · Individual Artist: ${fmt(r.individual)}`}</title>
              </rect>
              <rect x={x0 + bw} y={base - h(r.institution)} width={ow} height={h(r.institution)} fill={COLORS.institution}>
                <title>{`${monthLabel(r.month)} · Organisation: ${fmt(r.institution)}`}</title>
              </rect>
            </g>
          );
        })}
        <polyline
          points={totals.map((v, i) => `${cx(i)},${y(v)}`).join(" ")}
          fill="none"
          stroke={COLORS.total}
          strokeWidth="2.5"
          strokeLinejoin="round"
        />
        {totals.map((v, i) => (
          <g key={rows[i].month}>
            <circle cx={cx(i)} cy={y(v)} r="4.5" fill="#fff" stroke={COLORS.total} strokeWidth="2.5" />
            <text x={cx(i)} y={y(v) - 10} textAnchor="middle" fontSize="12" fontWeight="600" fill="#14213d">{fmt(v)}</text>
          </g>
        ))}
        {rows.map((r, i) => (
          <text key={r.month} x={cx(i)} y={H - 8} textAnchor="middle" fontSize="11.5" fontWeight="500" fill="#14213d">{monthLabel(r.month)}</text>
        ))}
      </svg>
    </div>
  );
}

export type DonutPart = { key: string; label: string; value: number; color: string };

/** Colours for art forms (after the 3 category colours). */
export const ART_FORM_COLORS = [COLORS.individual, COLORS.group, COLORS.institution, COLORS.total, "#d63f6b", "#2e9e4f", "#b08a12", "#6b7a8f"];

/** "Registrations by Category" with a dropdown to switch to "by Art Form". */
function RegistrationsDonut({ data }: { data: DashboardData }) {
  const [view, setView] = useState<"category" | "art_form">("category");
  const byType = data.by_type ?? { individual: 0, group: 0, institution: 0 };
  let parts: DonutPart[];
  if (view === "category") {
    parts = [
      { key: "individual", label: "Individual Artist", value: byType.individual, color: COLORS.individual },
      { key: "group", label: "Artist Group", value: byType.group, color: COLORS.group },
      { key: "institution", label: "Organisation", value: byType.institution, color: COLORS.institution },
    ];
  } else {
    // The 7 largest art forms, the rest together as "Others".
    const rows = data.by_art_form ?? [];
    const top = rows.slice(0, 7);
    const rest = rows.slice(7).reduce((n, r) => n + r.count, 0);
    parts = [...top.map((r) => ({ name: r.name, count: r.count })), ...(rest ? [{ name: "Others", count: rest }] : [])]
      .map((r, i) => ({ key: r.name, label: r.name, value: r.count, color: ART_FORM_COLORS[i % ART_FORM_COLORS.length] }));
  }
  return (
    <section className="oh-card oh-panel" aria-labelledby="category-title">
      <div className="oh-panel-head">
        <h2 id="category-title"><i className="bi bi-bar-chart-line-fill" aria-hidden="true" /> Registrations by {view === "category" ? "Category" : "Art Form"}</h2>
        {/* Icon per view on the left, chevron on the right; the native select stays for keyboard / screen readers. */}
        <label className="oh-view-select">
          <i className={`bi ${view === "category" ? "bi-diagram-3" : "bi-palette"} oh-view-icon`} aria-hidden="true" />
          <select aria-label="Show registrations by" value={view} onChange={(e) => setView(e.target.value as typeof view)}>
            <option value="category">By Category</option>
            <option value="art_form">By Art Form</option>
          </select>
          <i className="bi bi-chevron-down oh-view-caret" aria-hidden="true" />
        </label>
      </div>
      {parts.length ? <CategoryDonut parts={parts} /> : <p className="oh-empty">No registrations yet.</p>}
    </section>
  );
}

export function CategoryDonut({ parts, label = "Registrations by category" }: { parts: DonutPart[]; label?: string }) {
  const total = parts.reduce((s, p) => s + p.value, 0);
  const pct = (v: number) => (total ? Math.round((v / total) * 1000) / 10 : 0);
  const r = 80, sw = 44, C = 2 * Math.PI * r;
  let offset = 0;

  return (
    <div className="oh-donut-wrap">
      <svg viewBox="0 0 220 220" role="img" aria-label={`${label}, ${fmt(total)} in total`}>
        <circle cx="110" cy="110" r={r} fill="none" stroke="#f1ece5" strokeWidth={sw} />
        {total > 0 &&
          parts.map((p) => {
            const len = (p.value / total) * C;
            const start = offset;
            offset += len;
            const mid = ((start + len / 2) / C) * 2 * Math.PI - Math.PI / 2;
            return (
              <g key={p.key}>
                <circle
                  cx="110" cy="110" r={r} fill="none" stroke={p.color} strokeWidth={sw}
                  strokeDasharray={`${len} ${C - len}`} strokeDashoffset={-start}
                  transform="rotate(-90 110 110)"
                />
                {pct(p.value) >= 6 && (
                  <text x={110 + Math.cos(mid) * r} y={110 + Math.sin(mid) * r + 4} textAnchor="middle" fontSize="11.5" fontWeight="700" fill="#fff">
                    {pct(p.value)}%
                  </text>
                )}
              </g>
            );
          })}
        <text x="110" y="110" textAnchor="middle" fontSize="24" fontWeight="700" fill="#14213d">{fmt(total)}</text>
        <text x="110" y="131" textAnchor="middle" fontSize="15" fill="#14213d">Total</text>
      </svg>
      <div className="oh-donut-legend">
        {parts.map((p) => (
          <div key={p.key}>
            <i className="oh-swatch" style={{ background: p.color, width: 16, height: 16 }} />
            <span>{p.label}</span>
            <b>{fmt(p.value)} ({pct(p.value)}%)</b>
          </div>
        ))}
      </div>
    </div>
  );
}

// ---- Lists ----------------------------------------------------------------

const ACT_ICON: Record<Activity["kind"], string> = {
  approved: "bi-check-lg",
  rejected: "bi-x-lg",
  registered: "bi-person-plus",
  event: "bi-calendar-event",
};

export function when(iso: string): string {
  const d = new Date(iso);
  const time = d.toLocaleTimeString("en-IN", { hour: "2-digit", minute: "2-digit", hour12: true }).toUpperCase();
  const today = new Date();
  const yesterday = new Date(today);
  yesterday.setDate(today.getDate() - 1);
  if (d.toDateString() === today.toDateString()) return time;
  if (d.toDateString() === yesterday.toDateString()) return `Yesterday, ${time}`;
  return `${String(d.getDate()).padStart(2, "0")} ${MONTHS.at(d.getMonth())}, ${time}`;
}

function RecentActivity({ items }: { items: Activity[] }) {
  if (!items.length) return <p className="oh-empty">No recent activity.</p>;
  return (
    <ul className="oh-activity">
      {items.map((a, i) => (
        <li key={`${a.at}-${i}`}>
          <span className={`oh-act-icon act-${a.kind}`} aria-hidden="true"><i className={`bi ${ACT_ICON[a.kind]}`} /></span>
          <div>
            <div className="oh-act-title"><b>{a.title}</b> – {a.name}</div>
            {a.meta && <div className="oh-act-meta">{a.meta}</div>}
          </div>
          <time className="oh-act-time" dateTime={a.at}>{when(a.at)}</time>
        </li>
      ))}
    </ul>
  );
}

function UpcomingTable({ rows, previewBase }: { rows: UpcomingEvent[]; previewBase: string | null }) {
  if (!rows.length) return <p className="oh-empty">No upcoming events.</p>;
  const date = (s: string) => `${s.slice(8, 10)} ${MONTHS.at(Number(s.slice(5, 7)) - 1)} ${s.slice(0, 4)}`;
  return (
    <div className="table-responsive">
      <table className="oh-table">
        <thead>
          <tr><th>Event ID</th><th>Title</th><th>Organised By</th><th>Location</th><th>Event Date</th><th>Status</th></tr>
        </thead>
        <tbody>
          {rows.map((e) => {
            const code = `EVT-${String(e.id).padStart(5, "0")}`;
            return (
              <tr key={e.id}>
                <td>{previewBase ? <Link href={`${previewBase}/preview?id=${e.id}`}>{code}</Link> : code}</td>
                <td className="oh-wrap">{e.title}</td>
                <td className="oh-wrap">{e.organised_by ?? "—"}</td>
                <td>{e.location ?? "—"}</td>
                <td>{date(e.event_date)}</td>
                <td><span className={`oh-status${e.status === "Published" ? "" : " off"}`}>{e.status}</span></td>
              </tr>
            );
          })}
        </tbody>
      </table>
    </div>
  );
}

/** Colour and one-line help of each artist module, by its page_url. Others show the name only. */
const MODULE_INFO: Record<string, [tone: string, text: string]> = {
  "/application": ["kpi-lilac", "Registration status and profile changes"],
  "/profile": ["kpi-lilac", "Your details, art forms and portfolio"],
  "/group-members": ["kpi-lilac", "Add and manage the artists in your group or organisation"],
  "/my-groups": ["kpi-lilac", "Create artist groups and open them"],
  "/registration-card": ["kpi-lilac", "View, print or save your identity card"],
  "/opportunities": ["kpi-peach", "Events that match your art form and location"],
  "/saved-opportunities": ["kpi-peach", "Opportunities you saved for later"],
  "/booking-requests": ["kpi-mint", "Accept or decline requests from partners"],
  "/performances": ["kpi-sky", "Bookings confirmed with you"],
  "/calendar": ["kpi-sky", "Mark the days you can perform"],
  "/engagement-history": ["kpi-sky", "Past bookings and partner feedback"],
  "/notifications": ["kpi-mint", "Messages about your account and bookings"],
  "/privacy-settings": ["kpi-sky", "Directory visibility, data correction and deletion"],
  "/performance-centres": ["kpi-peach", "Places to perform or practise"],
  "/upcoming-workshops": ["kpi-peach", "Training by the Zonal Cultural Centres"],
};

/** Artist accounts: their modules as cards. The Dashboard itself is left out (it is this page). */
function ModulesGrid({ modules, summary: s }: { modules: DashboardData["modules"]; summary: DashboardData["artist_summary"] }) {
  const { href } = useConsole();
  const shown = modules.filter((m) => m.url !== "/dashboard");
  // Things waiting in a module: [number, what it counts].
  const counts: Record<string, [number, string]> = s ? {
    "/opportunities": [s.open_opportunities, "open"],
    "/booking-requests": [s.pending_requests, "pending"],
    "/performances": [s.confirmed, "confirmed"],
    "/saved-opportunities": [s.saved, "saved"],
    "/notifications": [s.unread_notifications, "unread"],
    "/group-members": [s.members ?? 0, s.members === 1 ? "member" : "members"],
  } : {};
  return (
    <section className="oh-card oh-panel" aria-labelledby="modules-title">
      <div className="oh-panel-head">
        <h2 id="modules-title"><i className="bi bi-grid" aria-hidden="true" /> Your Modules</h2>
        <span className="oh-mod-total">{shown.length} available</span>
      </div>
      {shown.length ? (
        <div className="oh-mods">
          {shown.map((m) => {
            const [tone, text] = MODULE_INFO[m.url] ?? ["kpi-peach", ""];
            const [n, what] = counts[m.url] ?? [0, ""];
            return (
              <Link key={m.id} className={`oh-mod ${tone}`} href={href(m.url)}>
                <span className="oh-mod-icon" aria-hidden="true"><i className={`bi ${m.icon}`} /></span>
                <span className="oh-mod-text">
                  <span className="oh-mod-name">{m.name}{n > 0 && <span className="oh-mod-count">{fmt(n)} {what}</span>}</span>
                  {text && <small>{text}</small>}
                </span>
                <i className="bi bi-chevron-right oh-mod-go" aria-hidden="true" />
              </Link>
            );
          })}
        </div>
      ) : (
        <p className="oh-empty">No modules are currently available for your account.</p>
      )}
    </section>
  );
}
