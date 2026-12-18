"use client";

// Opportunities & bookings
//   Engagement Partner (role 11)          /partner/requirements[/create|/edit?id=|/view?id=]
//   Artist / Group / Organisation (5,6,7) /artist/opportunities[/view?id=], /artist/booking-requests,
//                                         /artist/performances, /artist/saved-opportunities, /artist/engagement-history
//   Admin (full) / ZCC (view)             /admin/bookings[/confirmed|/view?id=]
// A partner posts an opportunity. "Public" ones are emailed to approved artists
// whose art form / location / language fit; "invite only" ones reach only the
// artists the partner sends an engagement request to (Search Artists). Artists
// accept / decline; the partner confirms on call or by email, records the
// booking, marks it completed, gives feedback and adds event photos / videos.
// There is no payment on the platform. Backend: BookingService.
/* eslint-disable @next/next/no-img-element -- uploads are served by the Laravel host */
import { formatTime } from "@/lib/time";
import Link from "next/link";
import OtpField from "@/components/auth/OtpField";
import { useCallback, useEffect, useMemo, useState } from "react";
import { useRouter, useSearchParams } from "next/navigation";
import { http, toFormData } from "@/lib/api/http";
import { ApiError } from "@/lib/api/client";
import { useConsole } from "@/context/ConsoleContext";
import { useApiData } from "../crud/useApi";
import { dash, formatDate } from "../crud/common";
import { Pagination } from "../ui/DataTable";
import PageHeader, { ErrorBox, Loader } from "../ui/PageHeader";
import PageBand from "../ui/PageBand";
import FormCard from "../ui/FormCard";
import FormDialog from "../ui/FormDialog";
import { confirmAction, confirmDelete, failure, promptText, deleted, success, type Tone } from "../ui/alerts";
import { FileInput, FormErrorNote, MultiSelect, SelectInput, TextArea, TextInput, toOptions, type Option } from "../ui/fields";
import { liveCheck, validateBeforeSubmit } from "@/lib/form-check";
import SearchSelect from "@/components/common/SearchSelect";
import ArtistPickerDialog, { type PickedArtist } from "./artist-picker";
import { CONSOLE_BASE } from "@/lib/console-base";
import { SITE_NAME } from "@/lib/site";

// ------------------------------------------------------------------ types

type ReqStatus = "draft" | "open" | "booked" | "closed" | "cancelled";
type IdName = { id: number; name: string };
export type Meta = { current_page: number; last_page: number; total: number; from: number | null; to: number | null };

export type Requirement = {
  id: number; reference: string; title: string; programme_type: string | null; status: ReqStatus; status_label: string; live: boolean;
  organisation: string; organisation_type: string | null; organisation_verified: boolean;
  art_form_id: number; sub_art_form_id: number | null; art_form: string | null; sub_art_form: string | null;
  artist_type: number | null; artist_type_label: string; language_id: number | null; language: string | null; performers_needed: number | null;
  event_date: string; event_end_date: string | null; event_time: string | null; end_time: string | null; duration: string | null; venue: string; city: string | null;
  state_id: number; district_id: number | null; state: string | null; district: string | null; match_scope: string; match_scope_label: string;
  visibility: "public" | "invite_only"; visibility_label: string | null;
  /** Invite only: preferred artists picked in the form (sent the request on publish). */
  selected_artists?: PickedArtist[];
  audience_size: string | null; budget: string | null; description: string; technical_requirements: string | null;
  artist_requirements: string | null; additional_instructions: string | null; respond_by: string | null;
  contact_name: string; contact_mobile: string; contact_email: string;
  /** OTP-verified for the saved value (also a draft saved after verifying): publishing needs no new OTP. */
  contact_email_verified?: boolean; contact_mobile_verified?: boolean; published_at: string | null; closed_at: string | null;
  close_reason: string | null; created_at: string | null;
  /** Artists / groups asked for ("+ Add Artist / Group"); each row has one or more art forms. */
  slots?: ReqSlot[];
  venue_map_url?: string | null;
  stats?: { matched: number; notified: number; invited: number; interested: number; declined: number; booked: number };
};

export type ReqSlot = {
  art_form_ids: number[]; art_forms: string[]; artist_type: number | null; artist_type_label: string;
  sub_art_form_ids?: number[]; sub_art_forms?: string[];
  sub_art_form_id: number | null; sub_art_form: string | null; language_id: number | null; language: string | null; performers_needed: number | null;
};

export type MatchState = {
  match_id: number; source: "matched" | "invited"; invited: boolean; invited_at: string | null; invite_message: string | null;
  email_status: string; notified_at: string | null; interest: "pending" | "interested" | "not_available"; interest_label: string;
  interest_note: string | null; responded_at: string | null; booking_status: BookingStatus | null; booking_label: string | null;
  confirmed_via: string | null; confirmed_via_label: string | null; confirmed_on: string | null; agreed_fee: string | null;
  booking_remarks: string | null; booked_at: string | null; saved: boolean; rating: number | null; feedback: string | null; feedback_at: string | null;
  /** Feedback after the event: partner (rating / feedback) and artist (artist_*); "Did the performance take place?" from both. */
  partner_performed?: boolean | null; artist_performed?: boolean | null; artist_rating?: number | null; artist_feedback?: string | null;
  artist_feedback_at?: string | null; completed_by?: "partner" | "artist" | "auto" | null;
  /** The event is over and the booking was confirmed: both sides can answer. */
  feedback_open?: boolean;
  /** Days both sides have to answer after the event. */
  feedback_days?: number;
  /** Last day to answer; a booking still confirmed after it is completed automatically. */
  feedback_due?: string | null;
};
export type BookingStatus = "confirmed" | "completed" | "not_performed" | "cancelled";
type ArtistInfo = { id: number; name: string; type: string; regno: string | null; email: string | null; mobile: string | null; location: string; art_forms: string[]; photo: string | null; accredited?: boolean };
type MatchRow = ArtistInfo & MatchState;
export type Media = { id: number; type: "photo" | "video" | "youtube"; url: string; caption: string | null };

/** Result popup of close / cancel / reopen. */
const STATUS_RESULT: Record<"close" | "cancel" | "reopen", [string, Tone]> = {
  close: ["Closed!", "info"], cancel: ["Cancelled!", "alert"], reopen: ["Reopened!", "success"],
};

const REQ_BADGE: Record<ReqStatus, string> = {
  draft: "bg-secondary", open: "bg-success", booked: "bk-badge-booked", closed: "bg-dark", cancelled: "bg-danger",
};
export const INTEREST_BADGE: Record<string, string> = { pending: "bg-light text-muted border", interested: "bg-success", not_available: "bg-secondary" };
export const BOOKING_BADGE: Record<string, string> = { confirmed: "bk-badge-booked", completed: "bg-success", not_performed: "bg-warning text-dark", cancelled: "bg-danger" };

export function ReqBadge({ r }: { r: Pick<Requirement, "status" | "status_label"> }) {
  return <span className={`badge ${REQ_BADGE[r.status] ?? "bg-secondary"}`}>{r.status_label}</span>;
}

export const dateRange = (r: Pick<Requirement, "event_date" | "event_end_date">) =>
  r.event_end_date && r.event_end_date !== r.event_date ? `${formatDate(r.event_date)} to ${formatDate(r.event_end_date)}` : formatDate(r.event_date);
const timeRange = (r: Pick<Requirement, "event_time" | "end_time">) => (r.event_time ? `${formatTime(r.event_time)}${r.end_time ? ` – ${formatTime(r.end_time)}` : ""}` : "");
const place = (r: Pick<Requirement, "venue" | "city"> & { district?: string | null; state?: string | null }) =>
  [r.venue, r.city, r.district, r.state].filter(Boolean).filter((v, i, a) => a.indexOf(v) === i).join(", ");

export function Panel({ icon, title, action, children }: { icon: string; title: string; action?: React.ReactNode; children: React.ReactNode }) {
  return (
    <section className="oh-card oh-panel ar-panel">
      <div className="oh-panel-head">
        <h2><i className={`bi ${icon}`} aria-hidden="true" /> {title}</h2>
        {action}
      </div>
      {children}
    </section>
  );
}

export function Kpi({ icon, label, value, tone }: { icon: string; label: string; value: number; tone?: "ok" | "bad" | "warn" }) {
  return (
    <div className={`ar-kpi${tone ? ` ${tone}` : ""}`}>
      <i className={`bi ${icon}`} aria-hidden="true" />
      <div><b>{value.toLocaleString("en-IN")}</b><small>{label}</small></div>
    </div>
  );
}

export function Stars({ value }: { value: number }) {
  return (
    <span className="bk-stars" role="img" aria-label={`${value} out of 5`}>
      {[1, 2, 3, 4, 5].map((n) => <i key={n} className={`bi ${n <= value ? "bi-star-fill" : "bi-star"}`} aria-hidden="true" />)}
    </span>
  );
}

/** Only http(s) links are rendered as links (never javascript: etc.). */
const isWebUrl = (u: string | null | undefined): u is string => !!u && /^https?:\/\/\S+$/i.test(u.trim());

/** All the opportunity fields, grouped. */
function RequirementDetails({ r, showContact = true }: { r: Requirement; showContact?: boolean }) {
  return (
    <>
      <Panel icon="bi-calendar-event" title="Event">
        <dl className="ar-dl">
          <div><dt>Event Date</dt><dd>{dateRange(r)}</dd></div>
          <div><dt>Time</dt><dd>{timeRange(r) || "—"}</dd></div>
          <div><dt>Event Category</dt><dd>{dash(r.programme_type)}</dd></div>
          <div><dt>Performance Duration</dt><dd>{dash(r.duration)}</dd></div>
          <div>
            <dt>Venue</dt>
            <dd>
              {place(r)}
              {isWebUrl(r.venue_map_url) && (
                <a className="d-block small" href={r.venue_map_url} target="_blank" rel="noopener noreferrer"><i className="bi bi-geo-alt-fill me-1" aria-hidden="true" />View on Google Maps</a>
              )}
            </dd>
          </div>
          <div><dt>Audience Size</dt><dd>{dash(r.audience_size)}</dd></div>
          <div><dt>Honorarium (Mutually agreed amount)</dt><dd>{dash(r.budget)}</dd></div>
          <div><dt>Last Date to Respond</dt><dd>{formatDate(r.respond_by)}</dd></div>
          <div><dt>Posted by</dt><dd>{r.organisation}{r.organisation_verified && <i className="bi bi-patch-check-fill text-success ms-1" title="Verified partner" aria-label="Verified partner" />}{r.organisation_type ? <small className="d-block text-muted">{r.organisation_type}</small> : null}</dd></div>
        </dl>
      </Panel>
      <Panel icon="bi-palette" title="Artist Requirement">
        {r.slots && r.slots.length > 0 ? (
          <ul className="bk-slot-list mb-3">
            {r.slots.map((s, i) => (
              <li key={i}>
                <dl className="ar-dl mb-0">
                  <div><dt>Art Forms</dt><dd>{s.art_forms.join(", ") || "—"}</dd></div>
                  <div><dt>Sub Art Form</dt><dd>{(s.sub_art_forms ?? (s.sub_art_form ? [s.sub_art_form] : [])).join(", ") || "Any"}</dd></div>
                  <div><dt>Artist Type</dt><dd>{s.artist_type_label}</dd></div>
                  {s.language && <div><dt>Language</dt><dd>{s.language}</dd></div>}
                  {s.artist_type !== 5 && <div><dt>Number of Artists</dt><dd>{dash(s.performers_needed)}</dd></div>}
                </dl>
              </li>
            ))}
          </ul>
        ) : (
          <dl className="ar-dl">
            <div><dt>Art Form</dt><dd>{[r.art_form, r.sub_art_form].filter(Boolean).join(" – ") || "—"}</dd></div>
            <div><dt>Artist Type</dt><dd>{r.artist_type_label}</dd></div>
            <div><dt>Language</dt><dd>{r.language ?? "Any"}</dd></div>
            {r.artist_type !== 5 && <div><dt>Number of Artists</dt><dd>{dash(r.performers_needed)}</dd></div>}
          </dl>
        )}
        {r.visibility === "public" && (
          <dl className="ar-dl"><div><dt>Artists From</dt><dd>{r.match_scope === "india" ? "All India" : r.match_scope === "district" ? `${dash(r.district)} district` : dash(r.state)}</dd></div></dl>
        )}
        {r.artist_requirements && (<><h3 className="bk-subhead">Any Specific Instructions</h3><p className="mb-0 bk-pre">{r.artist_requirements}</p></>)}
      </Panel>
      <Panel icon="bi-card-text" title="About the Event">
        <p className="mb-0 bk-pre">{r.description}</p>
        {r.technical_requirements && (<><h3 className="bk-subhead">Technical Requirements</h3><p className="mb-0 bk-pre">{r.technical_requirements}</p></>)}
        {r.additional_instructions && (<><h3 className="bk-subhead">Additional Instructions</h3><p className="mb-0 bk-pre">{r.additional_instructions}</p></>)}
      </Panel>
      {showContact && (
        <Panel icon="bi-telephone" title="Contact Person">
          <ContactCard name={r.contact_name} mobile={r.contact_mobile} email={r.contact_email} />
        </Panel>
      )}
    </>
  );
}

export function ContactCard({ name, mobile, email }: { name: string; mobile: string | null; email: string | null }) {
  return (
    <div className="bk-contact">
      <b>{name}</b>
      {mobile && <a href={`tel:+91${mobile}`}><i className="bi bi-telephone" aria-hidden="true" /> {mobile}</a>}
      {email && <a href={`mailto:${email}`}><i className="bi bi-envelope" aria-hidden="true" /> {email}</a>}
    </div>
  );
}

export function StatusTabs<K extends string>({ tabs, active, counts, onChange }: { tabs: [K, string][]; active: K; counts?: Partial<Record<K, number>>; onChange: (k: K) => void }) {
  return (
    <div className="ar-status-tabs" role="tablist">
      {tabs.map(([k, label]) => (
        <button key={k} type="button" role="tab" aria-selected={active === k} className={active === k ? "active" : ""} onClick={() => onChange(k)}>
          {label}
          {counts && counts[k] !== undefined && <span className="ar-count">{counts[k]}</span>}
        </button>
      ))}
    </div>
  );
}

export function MediaGallery({ items, onDelete }: { items: Media[]; onDelete?: (m: Media) => void }) {
  if (!items.length) return <p className="text-muted small mb-0">No photos or videos yet.</p>;
  const youtubeId = (u: string) => u.match(/(?:v=|youtu\.be\/|embed\/|shorts\/)([\w-]{6,})/)?.[1];
  return (
    <div className="bk-media-grid">
      {items.map((m) => (
        <figure key={m.id} className="bk-media">
          {m.type === "photo" ? (
            <a href={m.url} target="_blank" rel="noopener noreferrer"><img src={m.url} alt={m.caption ?? "Event photo"} loading="lazy" /></a>
          ) : m.type === "video" ? (
            <video src={m.url} controls preload="metadata" />
          ) : youtubeId(m.url) ? (
            <iframe src={`https://www.youtube-nocookie.com/embed/${youtubeId(m.url)}`} title={m.caption ?? "Event video"} loading="lazy" allowFullScreen />
          ) : (
            <a href={m.url} target="_blank" rel="noopener noreferrer" className="bk-media-link"><i className="bi bi-youtube" aria-hidden="true" /> Watch video</a>
          )}
          <figcaption>
            <span>{m.caption ?? (m.type === "photo" ? "Photo" : "Video")}</span>
            {onDelete && (
              <button type="button" className="btn btn-sm btn-link text-danger p-0" onClick={() => onDelete(m)} aria-label="Remove media"><i className="bi bi-trash" /></button>
            )}
          </figcaption>
        </figure>
      ))}
    </div>
  );
}

// ------------------------------------------------ linked artists table

/** The feedback the partner gave for a booking: rating (or "Did not perform"), remarks and date. */
function GivenFeedback({ m, label }: { m: MatchRow; label: string }) {
  if (!m.feedback_at && !m.rating) return null;
  return (
    <div className="bk-given-fb">
      <b>{label}</b>
      {m.rating ? <Stars value={m.rating} /> : m.partner_performed === false && <span className="text-danger">Did not perform</span>}
      {m.feedback && <p>“{m.feedback}”</p>}
      {m.feedback_at && <small>{formatDate(m.feedback_at)}</small>}
    </div>
  );
}

function MatchTable({ rows, mode, live, onBook, onUpdate, onFeedback }: {
  rows: MatchRow[]; mode: "partner" | "admin"; live: boolean;
  onBook?: (m: MatchRow) => void; onUpdate?: (m: MatchRow, status: "completed" | "cancelled") => void; onFeedback?: (m: MatchRow) => void;
}) {
  const [filter, setFilter] = useState<"all" | "invited" | "interested" | "booked">("all");
  const shown = rows.filter((m) => (filter === "invited" ? m.invited : filter === "interested" ? m.interest === "interested" : filter === "booked" ? !!m.booking_status : true));
  const counts = {
    all: rows.length, invited: rows.filter((m) => m.invited).length,
    interested: rows.filter((m) => m.interest === "interested").length, booked: rows.filter((m) => m.booking_status).length,
  };

  return (
    <>
      <div className="mb-2">
        <StatusTabs tabs={[["all", "All"], ["invited", "Requests Sent"], ["interested", "Accepted / Interested"], ["booked", "Bookings"]]} active={filter} counts={counts} onChange={setFilter} />
      </div>
      {!rows.length ? (
        <p className="text-muted mb-0">No artists yet. {mode === "partner" && "Publish the opportunity to notify matching artists, or send engagement requests from Search Artists."}</p>
      ) : (
        <div className="table-responsive">
          <table className="table table-bordered table-data align-middle bk-match-table">
            <thead>
              <tr>
                <th>Artist</th>
                <th>Art Form / Location</th>
                <th>Contact</th>
                <th>Response</th>
                <th>Booking</th>
                {mode === "partner" && <th className="bk-col-action">Action</th>}
              </tr>
            </thead>
            <tbody>
              {!shown.length ? (
                <tr><td colSpan={6} className="text-center py-3 text-muted">Nothing here yet.</td></tr>
              ) : shown.map((m) => (
                <tr key={m.match_id} className={m.booking_status === "confirmed" ? "bk-row-booked" : ""}>
                  <td>
                    <div className="d-flex align-items-center gap-2">
                      <span className="bk-avatar">{m.photo ? <img src={m.photo} alt="" /> : <i className="bi bi-person" aria-hidden="true" />}</span>
                      <div className="min-w-0">
                        <b className="d-block">{mode === "partner" ? <Link href={`${CONSOLE_BASE}/find-artists/view?id=${m.id}`}>{m.name}</Link> : m.name}</b>
                        <small className="text-muted">{m.type}{m.regno ? ` · ${m.regno}` : ""}</small>
                        <small className="d-block">{m.invited ? <span className="badge bg-info text-dark">Request sent {formatDate(m.invited_at)}</span> : <span className="badge bg-light text-muted border">Matched</span>}</small>
                      </div>
                    </div>
                  </td>
                  <td className="small">{m.art_forms.join(", ") || "—"}<br /><span className="text-muted">{m.location || "—"}</span></td>
                  <td className="small text-nowrap">
                    {m.mobile && <a href={`tel:+91${m.mobile}`} className="d-block"><i className="bi bi-telephone me-1" />{m.mobile}</a>}
                    {m.email && <a href={`mailto:${m.email}`} className="d-block text-break"><i className="bi bi-envelope me-1" />{m.email}</a>}
                    {!m.mobile && !m.email && <small className="d-block text-muted">Shared once the artist accepts</small>}
                    <small className="text-muted">{m.email_status === "sent" ? `Emailed ${formatDate(m.notified_at)}` : m.email_status === "failed" ? "Email failed" : "Email pending"}</small>
                  </td>
                  <td>
                    <span className={`badge ${INTEREST_BADGE[m.interest] ?? "bg-secondary"}`}>{m.interest_label}</span>
                    {m.interest_note && <small className="d-block text-muted mt-1">“{m.interest_note}”</small>}
                  </td>
                  <td className="small">
                    {m.booking_status ? (
                      <>
                        <span className={`badge ${BOOKING_BADGE[m.booking_status] ?? "bg-secondary"}`}>{m.booking_label}</span>
                        {m.confirmed_via_label && <span className="d-block mt-1">via {m.confirmed_via_label} on {formatDate(m.confirmed_on)}</span>}
                        {m.agreed_fee && <span className="d-block">Agreed: {m.agreed_fee}</span>}
                        {m.booking_remarks && <span className="d-block text-muted">{m.booking_remarks}</span>}
                        {m.completed_by === "auto" && <span className="d-block text-muted">Completed automatically (no feedback in {m.feedback_days ?? 3} days)</span>}
                        {mode === "admin" && <GivenFeedback m={m} label="Partner feedback" />}
                        {m.artist_feedback_at && (
                          <span className="d-block mt-1 bk-artist-fb">
                            <b>Artist:</b> {m.artist_performed ? "Performed" : "Did not perform"}
                            {m.artist_rating ? <> · <Stars value={m.artist_rating} /></> : null}
                            {m.artist_feedback && <span className="d-block text-muted">“{m.artist_feedback}”</span>}
                          </span>
                        )}
                        {m.booking_status === "confirmed" && m.feedback_open && m.feedback_due && (
                          <span className="d-block text-danger mt-1"><i className="bi bi-alarm me-1" aria-hidden="true" />Feedback due by {formatDate(m.feedback_due)}</span>
                        )}
                      </>
                    ) : "—"}
                  </td>
                  {mode === "partner" && (
                    <td className="text-nowrap">
                      {live && m.interest === "interested" && (!m.booking_status || m.booking_status === "cancelled") && (
                        <button type="button" className="btn btn-sm btn-success" onClick={() => onBook?.(m)}>
                          <i className="bi bi-check2-circle me-1" />Record Booking
                        </button>
                      )}
                      {live && m.interest !== "interested" && !m.booking_status && <small className="text-muted">Awaiting acceptance</small>}
                      {m.booking_status === "confirmed" && !m.feedback_open && (
                        <button type="button" className="btn btn-sm btn-outline-danger" title="Cancel booking" aria-label="Cancel booking" onClick={() => onUpdate?.(m, "cancelled")}>
                          <i className="bi bi-x-circle" />
                        </button>
                      )}
                      <GivenFeedback m={m} label="Your feedback" />
                      {/* After the event: "Did the artist perform?" + rating. */}
                      {m.feedback_open && (
                        <button type="button" className={`btn btn-sm ${m.feedback_at ? "btn-outline-warning" : "btn-warning"}`} onClick={() => onFeedback?.(m)}>
                          <i className="bi bi-star me-1" />{m.feedback_at ? "Edit Feedback" : "Give Feedback"}
                        </button>
                      )}
                    </td>
                  )}
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}
    </>
  );
}

function Dialog({ title, icon, busy, onClose, onSubmit, submitLabel, children, errors, setErrors }: {
  title: string; icon: string; busy: boolean; onClose: () => void; onSubmit: (e: React.FormEvent<HTMLFormElement>) => void; submitLabel: string; children: React.ReactNode;
  /** Pass both to re-check fields live after the first submit (lib/form-check) and show the error note. */
  errors?: Record<string, string[]>; setErrors?: React.Dispatch<React.SetStateAction<Record<string, string[]>>>;
}) {
  useEffect(() => {
    const onKey = (e: KeyboardEvent) => e.key === "Escape" && !busy && onClose();
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [busy, onClose]);
  return (
    <>
      <div className="modal d-block" role="dialog" aria-modal="true" aria-labelledby="bk-dialog-title" tabIndex={-1}>
        <div className="modal-dialog modal-dialog-centered">
          <form className="modal-content bk-dialog" onSubmit={onSubmit} noValidate {...(setErrors ? liveCheck(setErrors) : {})}>
            <div className="modal-header">
              <h2 className="modal-title h5" id="bk-dialog-title"><i className={`bi ${icon} me-2`} />{title}</h2>
              <button type="button" className="btn-close" aria-label="Close" onClick={onClose} disabled={busy} />
            </div>
            <div className="modal-body">{errors && <FormErrorNote errors={errors} />}{children}</div>
            <div className="modal-footer">
              <button type="button" className="border-btn rounded-2 py-2 px-3" onClick={onClose} disabled={busy}>Cancel</button>
              <button type="submit" className="cms-btn rounded-2 py-2 px-3" disabled={busy}>
                {busy && <span className="spinner-border spinner-border-sm me-2" aria-hidden="true" />}{submitLabel}
              </button>
            </div>
          </form>
        </div>
      </div>
      <div className="modal-backdrop show" />
    </>
  );
}

/** Record a booking that was confirmed on call or by email. */
function BookingDialog({ match, requirementId, onClose, onSaved }: { match: MatchRow; requirementId: number; onClose: () => void; onSaved: () => void }) {
  const today = new Date().toISOString().slice(0, 10);
  const [f, setF] = useState({ confirmed_via: "call", confirmed_on: today, agreed_fee: "", remarks: "" });
  const [errors, setErrors] = useState<Record<string, string[]>>({});
  const [busy, setBusy] = useState(false);

  async function save(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();
    if (!validateBeforeSubmit(e.currentTarget, setErrors)) return;
    setBusy(true);
    try {
      const res = await http.post(`/partner/requirements/${requirementId}/matches/${match.match_id}/booking`, f);
      await success(res.message, "Booking recorded");
      onSaved();
    } catch (ex) {
      if (ex instanceof ApiError && Object.keys(ex.errors).length) setErrors(ex.errors);
      else await failure(ex);
    } finally {
      setBusy(false);
    }
  }

  return (
    <Dialog title="Record Booking" icon="bi-check2-circle" busy={busy} onClose={onClose} onSubmit={save} submitLabel="Confirm Booking" errors={errors} setErrors={setErrors}>
      <p className="mb-3">Booking <b>{match.name}</b> ({match.type}). Record it once you have confirmed the programme with the artist on call or by email; the artist is informed.</p>
      <fieldset className="mb-3">
        <legend className="form-label fw-bold mb-2">Confirmed via <sup className="text-danger">*</sup></legend>
        <div className="ap-radios">
          {[["call", "Phone call", "bi-telephone"], ["email", "Email", "bi-envelope"]].map(([v, l, icon]) => (
            <label key={v} className={`ap-chip${f.confirmed_via === v ? " on" : ""}`}>
              <input type="radio" name="confirmed_via" value={v} checked={f.confirmed_via === v} onChange={() => setF({ ...f, confirmed_via: v })} />
              <i className={`bi ${icon}`} aria-hidden="true" /> {l}
            </label>
          ))}
        </div>
        {errors.confirmed_via && <small className="text-danger d-block">{errors.confirmed_via[0]}</small>}
      </fieldset>
      <div className="row g-3">
        <div className="col-md-6">
          <TextInput name="confirmed_on" label="Confirmed On" type="date" required max={today} value={f.confirmed_on} onChange={(v) => setF({ ...f, confirmed_on: v })} error={errors.confirmed_on?.[0]} />
        </div>
        <div className="col-md-6">
          <TextInput name="agreed_fee" label="Agreed Honorarium (note)" placeholder="e.g. Rs 25,000 + travel" maxLength={100} value={f.agreed_fee} onChange={(v) => setF({ ...f, agreed_fee: v })}
            error={errors.agreed_fee?.[0]} help={`For your records only. No payment is made through ${SITE_NAME}.`} />
        </div>
        <div className="col-12">
          <TextArea name="remarks" label="Remarks" rows={2} maxLength={2000} value={f.remarks} onChange={(v) => setF({ ...f, remarks: v })} error={errors.remarks?.[0]} />
        </div>
      </div>
      {errors.booking && <div className="alert alert-danger mt-3 mb-0">{errors.booking[0]}</div>}
    </Dialog>
  );
}

/**
 * Feedback after the event, used by both sides: "Did the performance take place on
 * that date?" (Yes / No), a 1–5 rating when it did, and a note (required when it did not).
 * `locked`: the answer is already final (decided by the partner or automatically).
 */
function FeedbackFields({ question, rateLabel, locked, performed, setPerformed, rating, setRating, text, setText, errors }: {
  question: string; rateLabel: string; locked: boolean;
  performed: boolean | null; setPerformed: (v: boolean) => void; rating: number; setRating: (n: number) => void;
  text: string; setText: (v: string) => void; errors: Record<string, string[]>;
}) {
  return (
    <>
      <fieldset className="mb-3">
        <legend className="form-label fw-bold mb-2">{question} <sup className="text-danger">*</sup></legend>
        <div className="ap-radios" role="radiogroup">
          {([[true, "Yes", "bi-check2-circle"], [false, "No", "bi-x-circle"]] as const).map(([v, l, icon]) => (
            <label key={l} className={`ap-chip${performed === v ? " on" : ""}${locked ? " disabled" : ""}`}>
              <input type="radio" name="performed" value={v ? "1" : "0"} checked={performed === v} disabled={locked} onChange={() => setPerformed(v)} required title="Please answer Yes or No." />
              <i className={`bi ${icon}`} aria-hidden="true" /> {l}
            </label>
          ))}
        </div>
        {locked && <small className="text-muted d-block mt-1">This answer is final; you can still update the rating and remarks.</small>}
        {errors.performed && <small className="text-danger d-block">{errors.performed[0]}</small>}
      </fieldset>
      {performed === true && (
        <fieldset className="mb-3">
          <legend className="form-label fw-bold mb-1">{rateLabel} <sup className="text-danger">*</sup></legend>
          <div className="bk-rate" role="radiogroup" aria-label={rateLabel}>
            {[1, 2, 3, 4, 5].map((n) => (
              <label key={n} className={n <= rating ? "on" : ""}>
                <input type="radio" name="rating" value={n} checked={rating === n} onChange={() => setRating(n)} required title="Please select a rating." />
                <i className={`bi ${n <= rating ? "bi-star-fill" : "bi-star"}`} aria-hidden="true" />
                <span className="visually-hidden">{n} star{n > 1 ? "s" : ""}</span>
              </label>
            ))}
          </div>
          {errors.rating && <small className="text-danger d-block">{errors.rating[0]}</small>}
        </fieldset>
      )}
      <TextArea name="feedback" label={performed === false ? "What happened?" : "Remarks"} required={performed === false} rows={3} maxLength={2000}
        value={text} onChange={setText} error={errors.feedback?.[0]} />
    </>
  );
}

/** Partner: "Did the artist perform on that date?" + rating of the artist (after the event). */
function FeedbackDialog({ match, requirement, onClose, onSaved }: { match: MatchRow; requirement: Requirement; onClose: () => void; onSaved: () => void }) {
  // The partner's answer is final once given (or once completed automatically); it may still correct the artist's answer.
  const locked = match.booking_status !== "confirmed" && match.completed_by !== "artist";
  const [performed, setPerformed] = useState<boolean | null>(match.partner_performed ?? (locked ? match.booking_status === "completed" : null));
  const [rating, setRating] = useState(match.rating ?? 0);
  const [text, setText] = useState(match.feedback ?? "");
  const [errors, setErrors] = useState<Record<string, string[]>>({});
  const [busy, setBusy] = useState(false);

  async function save(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();
    if (!validateBeforeSubmit(e.currentTarget, setErrors)) return;
    setBusy(true);
    try {
      const res = await http.post(`/partner/requirements/${requirement.id}/matches/${match.match_id}/feedback`, { performed, rating: performed ? rating : null, feedback: text || null });
      await success(res.message, "Feedback saved");
      onSaved();
    } catch (ex) {
      if (ex instanceof ApiError && Object.keys(ex.errors).length) setErrors(ex.errors);
      else await failure(ex);
    } finally {
      setBusy(false);
    }
  }

  return (
    <Dialog title="Performance Feedback" icon="bi-star" busy={busy} onClose={onClose} onSubmit={save} submitLabel="Save Feedback" errors={errors} setErrors={setErrors}>
      <p className="mb-3">
        <b>{match.name}</b> was booked for <b>{dateRange(requirement)}</b>. The artist sees your answer and rating.
        {match.booking_status === "confirmed" && match.feedback_due && <> If no feedback is given by <b>{formatDate(match.feedback_due)}</b>, the performance is marked completed automatically.</>}
      </p>
      {match.artist_feedback_at && (
        <div className="alert alert-light border small">
          <b>Artist&apos;s answer:</b> {match.artist_performed ? "Performed" : "Did not perform"}
          {match.artist_rating ? <> · rated the event <Stars value={match.artist_rating} /></> : null}
          {match.artist_feedback && <span className="d-block text-muted mt-1">“{match.artist_feedback}”</span>}
        </div>
      )}
      <FeedbackFields question={`Did ${match.name} perform on ${dateRange(requirement)}?`} rateLabel="Rate the artist's performance" locked={locked}
        performed={performed} setPerformed={setPerformed} rating={rating} setRating={setRating} text={text} setText={setText} errors={errors} />
    </Dialog>
  );
}

/** Artist: "Did you perform on that date?" + rating of the organiser (after the event). */
function ArtistFeedbackPanel({ requirement: r, mine: m, onSaved }: { requirement: Requirement; mine: MatchState; onSaved: (m: MatchState) => void }) {
  const given = !!m.artist_feedback_at;
  const [editing, setEditing] = useState(!given);
  const [performed, setPerformed] = useState<boolean | null>(m.artist_performed ?? null);
  const [rating, setRating] = useState(m.artist_rating ?? 0);
  const [text, setText] = useState(m.artist_feedback ?? "");
  const [errors, setErrors] = useState<Record<string, string[]>>({});
  const [busy, setBusy] = useState(false);

  async function save(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();
    if (!validateBeforeSubmit(e.currentTarget, setErrors)) return;
    setBusy(true);
    try {
      const res = await http.post<MatchState>(`/artist/opportunities/${r.id}/feedback`, { performed, rating: performed ? rating : null, feedback: text || null });
      await success(res.message, "Feedback saved");
      setEditing(false);
      onSaved(res.data);
    } catch (ex) {
      if (ex instanceof ApiError && Object.keys(ex.errors).length) setErrors(ex.errors);
      else await failure(ex);
    } finally {
      setBusy(false);
    }
  }

  return (
    <Panel icon="bi-star" title="Your Feedback">
      {!editing ? (
        <>
          <p className="mb-1">{m.artist_performed ? <><i className="bi bi-check2-circle text-success me-1" />You performed on this date.</> : <><i className="bi bi-x-circle text-danger me-1" />You reported that you did not perform.</>}</p>
          {m.artist_rating ? <p className="mb-1">Your rating of the event: <Stars value={m.artist_rating} /></p> : null}
          {m.artist_feedback && <p className="mb-2 bk-pre small">{m.artist_feedback}</p>}
          <button type="button" className="border-btn rounded-2 py-1 px-3" onClick={() => setEditing(true)}><i className="bi bi-pencil me-1" />Edit Feedback</button>
        </>
      ) : (
        <form noValidate onSubmit={save} {...liveCheck(setErrors)}>
          {m.booking_status === "confirmed" && m.feedback_due && (
            <p className="small text-muted">Please answer by <b>{formatDate(m.feedback_due)}</b>. Without feedback the performance is marked completed automatically.</p>
          )}
          <FeedbackFields question={`Did you perform on ${dateRange(r)}?`} rateLabel="Rate the organiser / event" locked={false}
            performed={performed} setPerformed={setPerformed} rating={rating} setRating={setRating} text={text} setText={setText} errors={errors} />
          <div className="d-flex gap-2 mt-3">
            {given && <button type="button" className="border-btn rounded-2 py-2 px-3" disabled={busy} onClick={() => setEditing(false)}>Cancel</button>}
            <button type="submit" className="cms-btn rounded-2 py-2 px-3" disabled={busy}>
              {busy && <span className="spinner-border spinner-border-sm me-2" aria-hidden="true" />}Submit Feedback
            </button>
          </div>
        </form>
      )}
    </Panel>
  );
}

/** Event photos / videos for a published opportunity (partner). */
function MediaPanel({ requirementId, items, onChange }: { requirementId: number; items: Media[]; onChange: (m: Media[]) => void }) {
  const [type, setType] = useState<"photo" | "video" | "youtube">("photo");
  const [file, setFile] = useState<File | null>(null);
  const [url, setUrl] = useState("");
  const [caption, setCaption] = useState("");
  const [errors, setErrors] = useState<Record<string, string[]>>({});
  const [busy, setBusy] = useState(false);
  const [inputKey, setInputKey] = useState(0);

  async function upload(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();
    if (!validateBeforeSubmit(e.currentTarget, setErrors)) return;
    setBusy(true);
    setErrors({});
    try {
      const res = await http.post<Media[]>(`/partner/requirements/${requirementId}/media`, toFormData({
        media_type: type, file: type === "youtube" ? undefined : file ?? undefined, url: type === "youtube" ? url : undefined, caption: caption || undefined,
      }));
      onChange(res.data);
      setFile(null); setUrl(""); setCaption(""); setInputKey((k) => k + 1);
      await success(res.message, "Uploaded!");
    } catch (ex) {
      if (ex instanceof ApiError && Object.keys(ex.errors).length) setErrors(ex.errors);
      else await failure(ex);
    } finally {
      setBusy(false);
    }
  }

  async function remove(m: Media) {
    if (!(await confirmDelete(m.caption ? `"${m.caption}"` : "this media"))) return;
    try {
      const res = await http.delete<Media[]>(`/partner/requirements/${requirementId}/media/${m.id}`);
      onChange(res.data);
      await deleted(res.message);
    } catch (e) {
      await failure(e);
    }
  }

  return (
    <Panel icon="bi-images" title="Event Photos & Videos">
      <MediaGallery items={items} onDelete={remove} />
      <form className="row g-2 align-items-end mt-2" onSubmit={upload} noValidate {...liveCheck(setErrors)}>
        <div className="col-12"><FormErrorNote errors={errors} className="mb-0" /></div>
        <div className="col-md-3">
          <SelectInput name="media_type" label="Type" value={type} onChange={(v) => setType(v as typeof type)}
            options={[{ value: "photo", label: "Photo (max 5 MB)" }, { value: "video", label: "Video MP4 (max 50 MB)" }, { value: "youtube", label: "YouTube link" }]} />
        </div>
        <div className="col-md-4">
          {type === "youtube" ? (
            <TextInput name="media_url" label="YouTube Link" type="url" required pattern="https://(www\.|m\.)?(youtube\.com|youtu\.be)/.+" title="Enter a YouTube link (https://www.youtube.com/... or https://youtu.be/...)." placeholder="https://www.youtube.com/watch?v=…" value={url} onChange={setUrl} error={errors.url?.[0] ?? errors.media_url?.[0]} />
          ) : (
            <FileInput key={inputKey} name="media_file" label={type === "photo" ? "Photo" : "Video"} maxSizeMb={type === "photo" ? 5 : 50} accept={type === "photo" ? "image/jpeg,image/png,image/webp" : "video/mp4,video/webm"}
              required onChange={(fs) => setFile(fs[0] ?? null)} error={errors.file?.[0] ?? errors.media_file?.[0]} />
          )}
        </div>
        <div className="col-md-3"><TextInput name="media_caption" label="Caption" maxLength={255} value={caption} onChange={setCaption} error={errors.caption?.[0] ?? errors.media_caption?.[0]} /></div>
        <div className="col-md-2">
          <button type="submit" className="cms-btn rounded-2 py-2 px-3 w-100" disabled={busy || (type === "youtube" ? !url : !file)}>
            {busy ? <span className="spinner-border spinner-border-sm" aria-hidden="true" /> : <><i className="bi bi-upload me-1" />Add</>}
          </button>
        </div>
      </form>
    </Panel>
  );
}

// ======================================================= engagement partner

type PartnerList = { items: Requirement[]; meta: Meta; counts: Record<ReqStatus, number>; can_post: boolean };
const PARTNER_TABS: [string, string][] = [["", "All"], ["open", "Open"], ["booked", "Booked"], ["draft", "Drafts"], ["closed", "Closed"], ["cancelled", "Cancelled"]];

function ProfileNeeded() {
  return (
    <div className="alert alert-warning d-flex flex-wrap align-items-center gap-2">
      <i className="bi bi-info-circle" aria-hidden="true" />
      <span className="flex-grow-1">Complete your organisation details in Update Profile to post opportunities and send engagement requests.</span>
      <Link href={`${CONSOLE_BASE}/profile`} className="cms-btn rounded-2 py-1 px-3">Complete Profile</Link>
    </div>
  );
}

/** /partner/requirements */
export function RequirementList() {
  // ?status= preselects a tab (links from the dashboard).
  const initial = useSearchParams().get("status") ?? "";
  const [status, setStatus] = useState(PARTNER_TABS.some(([k]) => k === initial) ? initial : "");
  const [search, setSearch] = useState("");
  const [applied, setApplied] = useState("");
  const [page, setPage] = useState(1);
  const qs = new URLSearchParams(Object.entries({ status, search: applied, page: String(page) }).filter(([, v]) => v));
  const { data, error, loading, reload } = useApiData<PartnerList>(`/partner/requirements?${qs}`);
  const counts = data ? { "": Object.values(data.counts).reduce((a, b) => a + b, 0), ...data.counts } : undefined;
  const [viewId, setViewId] = useState<number | null>(null);
  const closeView = useCallback(() => setViewId(null), []);

  async function remove(r: Requirement) {
    if (!(await confirmDelete(`draft "${r.title}"`))) return;
    try {
      const res = await http.delete(`/partner/requirements/${r.id}`);
      await deleted(res.message);
      reload();
    } catch (e) {
      await failure(e);
    }
  }

  return (
    <div className="container-fluid ar-page ar-page-full pt-page">
      <PageBand title="My Opportunities" icon="bi-megaphone"
        subtitle="Public opportunities are emailed to verified artists, groups and institutes whose art form and location fit; invite-only ones reach only the artists you send engagement requests to.">
        {/* Shown at once (not after the list loads); hidden only when the profile is incomplete. */}
        {data?.can_post !== false && (
          <Link href={`${CONSOLE_BASE}/requirements/create`} className="pt-band-btn"><i className="bi bi-plus-lg" aria-hidden="true" />Post Opportunity</Link>
        )}
      </PageBand>
      {data && !data.can_post && <ProfileNeeded />}

      <div className="d-flex flex-wrap justify-content-between align-items-center gap-2 mb-3">
        <StatusTabs tabs={PARTNER_TABS} active={status} counts={counts} onChange={(k) => { setStatus(k); setPage(1); }} />
        <form className="d-flex gap-2" onSubmit={(e) => { e.preventDefault(); setApplied(search.trim()); setPage(1); }}>
          <input type="search" className="form-control" placeholder="Title or reference" aria-label="Search opportunities" value={search} onChange={(e) => setSearch(e.target.value)} />
          <button type="submit" className="theme-btn rounded-2 d-inline-flex align-items-center px-3">Search</button>
        </form>
      </div>

      <ErrorBox message={error} />
      {loading && !data ? <Loader /> : !data?.items.length ? (
        <div className="ar-empty"><i className="bi bi-megaphone" aria-hidden="true" /><p>{status || applied ? "No opportunities match this filter." : "No opportunities yet. Post one to reach artists for your event."}</p></div>
      ) : (
        <>
          <div className="table-responsive">
            <table className="table table-bordered table-data align-middle">
              <thead>
                <tr>
                  <th>Opportunity</th>
                  <th>Event Date &amp; Time</th>
                  <th>Art Form</th>
                  <th>Artists / Accepted / Booked</th>
                  <th>Status</th>
                  <th className="bk-col-action">Action</th>
                </tr>
              </thead>
              <tbody>
                {data.items.map((r) => (
                  <tr key={r.id}>
                    <td>
                      <Link href={`${CONSOLE_BASE}/requirements/view?id=${r.id}`} className="pt-title">{r.title}</Link>
                      <small className="d-block text-muted">{r.reference} · {place(r)}</small>
                      {r.visibility === "invite_only" && <span className="badge bg-info text-dark mt-1">Invite only</span>}
                    </td>
                    <td className="small text-nowrap">
                      <div>{formatDate(r.event_date)}{r.event_time ? `, ${formatTime(r.event_time)}` : ""}</div>
                      {(r.end_time || (r.event_end_date && r.event_end_date !== r.event_date)) && (
                        <div><span className="text-muted">to</span> {formatDate(r.event_end_date ?? r.event_date)}{r.end_time ? `, ${formatTime(r.end_time)}` : ""}</div>
                      )}
                    </td>
                    <td className="small">{[r.art_form, r.sub_art_form].filter(Boolean).join(" – ")}</td>
                    <td>{r.status === "draft" ? <span className="text-muted small">Not published</span> : (
                      <span className="pt-counts">
                        <span title="Artists reached"><i className="bi bi-people" aria-hidden="true" />{r.stats?.matched ?? 0}<span className="visually-hidden"> reached</span></span>
                        <span className="ok" title="Accepted / interested"><i className="bi bi-hand-thumbs-up" aria-hidden="true" />{r.stats?.interested ?? 0}<span className="visually-hidden"> accepted</span></span>
                        <span className="booked" title="Booked"><i className="bi bi-calendar2-check" aria-hidden="true" />{r.stats?.booked ?? 0}<span className="visually-hidden"> booked</span></span>
                      </span>
                    )}</td>
                    <td><ReqBadge r={r} /></td>
                    <td className="text-nowrap">
                      <button type="button" className="btn btn-sm btn-outline-info me-1" title="View" aria-label="View opportunity" onClick={() => setViewId(r.id)}><i className="bi bi-eye" /></button>
                      {(r.status === "draft" || r.live) && (
                        <Link href={`${CONSOLE_BASE}/requirements/edit?id=${r.id}`} className="btn btn-sm btn-outline-primary me-1" title="Edit" aria-label="Edit opportunity"><i className="bi bi-pencil-square" /></Link>
                      )}
                      {r.status === "draft" && (
                        <button type="button" className="btn btn-sm btn-outline-danger" title="Delete draft" aria-label="Delete draft" onClick={() => remove(r)}><i className="bi bi-trash" /></button>
                      )}
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
          <div className="d-flex flex-wrap justify-content-between align-items-center gap-2 mt-3">
            <small className="text-muted">Showing {data.meta.from ?? 0}–{data.meta.to ?? 0} of {data.meta.total}</small>
            <Pagination current={data.meta.current_page} pages={data.meta.last_page} onPage={setPage} />
          </div>
        </>
      )}
      {viewId !== null && <RequirementViewDialog id={viewId} onClose={closeView} onChanged={reload} />}
    </div>
  );
}

type Options = {
  art_forms: IdName[]; sub_art_forms: (IdName & { parent_id: number })[]; states: IdName[]; districts: (IdName & { state_id: number })[];
  languages: IdName[]; programme_types: string[]; audience_sizes: string[]; artist_types: Option[]; scopes: Option[]; visibility: Option[];
};
/** Set in backend/.env (BOOKING_MAX_ARTIST_ROWS, BOOKING_MAX_SELECTED_ARTISTS). */
type Limits = { slots: number; selected_artists: number };
type OptionsData = { options: Options; defaults: Record<string, string>; can_post: boolean; limits: Limits; otp?: { email: boolean; mobile: boolean } };

const EMPTY_FORM = {
  title: "", programme_type: "",
  event_date: "", event_end_date: "", event_time: "", end_time: "", duration: "", venue: "", venue_map_url: "", city: "", state_id: "", district_id: "",
  match_scope: "state", visibility: "public", audience_size: "", budget: "", description: "", technical_requirements: "",
  artist_requirements: "", additional_instructions: "", respond_by: "", contact_name: "", contact_mobile: "", contact_email: "",
};
type FormState = typeof EMPTY_FORM;

/** One artist / group asked for ("+ Add Artist / Group"). `key` is only for React. */
/** Artist Type "Individual Artist": the number of artists is not asked. */
const INDIVIDUAL = "5";

/** Value of a datetime-local box; `fallback` is shown for older records saved without a time. */
const dateTimeValue = (date: string, time: string, fallback: string) =>
  date ? `${date.slice(0, 10)}T${/^\d{2}:\d{2}/.test(time) ? time.slice(0, 5) : fallback}` : "";

type SlotForm = { key: number; art_form_ids: string[]; sub_art_form_ids: string[]; artist_type: string; language_id: string; performers_needed: string };
let slotKey = 0;
const newSlot = (): SlotForm => ({ key: ++slotKey, art_form_ids: [], sub_art_form_ids: [], artist_type: "", language_id: "", performers_needed: "" });

function fromRequirement(r: Requirement): FormState {
  const s = (v: unknown) => (v === null || v === undefined ? "" : String(v));
  return Object.fromEntries(Object.keys(EMPTY_FORM).map((k) => [k, s((r as unknown as Record<string, unknown>)[k])])) as FormState;
}

/**
 * Form rows from a saved opportunity. One art form per row: an older row with
 * several art forms becomes one row per art form (its sub categories go to
 * their own art form; the number of artists stays on the first).
 */
function slotsFrom(r: Requirement | null, subParent: (id: string) => string | undefined): SlotForm[] {
  const s = (v: unknown) => (v === null || v === undefined ? "" : String(v));
  if (r?.slots?.length) {
    return r.slots.flatMap((x) => {
      const subs = (x.sub_art_form_ids ?? (x.sub_art_form_id ? [x.sub_art_form_id] : [])).map(String);
      return x.art_form_ids.map(String).map((af, j) => ({
        key: ++slotKey, art_form_ids: [af], sub_art_form_ids: subs.filter((id) => subParent(id) === af),
        artist_type: s(x.artist_type), language_id: s(x.language_id), performers_needed: j === 0 ? s(x.performers_needed) : "",
      }));
    });
  }
  if (r?.art_form_id) {
    return [{ key: ++slotKey, art_form_ids: [String(r.art_form_id)], sub_art_form_ids: r.sub_art_form_id ? [String(r.sub_art_form_id)] : [], artist_type: s(r.artist_type), language_id: s(r.language_id), performers_needed: s(r.performers_needed) }];
  }
  return [newSlot()];
}

/** Performance Language is asked only for vocal sub categories (same list as BookingService::VOCAL_SUB_ART_FORMS). */
const VOCAL_SUBS = ["hindustani vocal", "carnatic vocal"];
const isVocalSub = (name: string) => VOCAL_SUBS.includes(name.trim().toLowerCase());

const slotPayload = (s: SlotForm) => ({
  art_form_ids: s.art_form_ids.map(Number), sub_art_form_ids: s.sub_art_form_ids.map(Number), artist_type: s.artist_type || null,
  language_id: s.language_id || null, performers_needed: s.artist_type === INDIVIDUAL ? null : s.performers_needed || null,
});

/** /partner/requirements/create and /partner/requirements/edit?id= */
export function RequirementForm() {
  const id = useSearchParams().get("id");
  const opts = useApiData<OptionsData>("/partner/requirements/options");
  const existing = useApiData<{ requirement: Requirement; editable: boolean }>(id ? `/partner/requirements/${encodeURIComponent(id)}` : null);

  if (opts.loading || (id && existing.loading)) return <Loader />;
  const err = opts.error ?? existing.error;
  if (err || !opts.data || (id && !existing.data)) {
    return <div className="container-fluid ar-page pt-page"><PageBand title="Opportunity" icon="bi-megaphone" backHref={`${CONSOLE_BASE}/requirements`} /><ErrorBox message={err ?? "Unable to load the form."} /></div>;
  }
  if (id && existing.data && !existing.data.editable) {
    return <div className="container-fluid ar-page pt-page"><PageBand title="Edit Opportunity" icon="bi-pencil-square" backHref={`${CONSOLE_BASE}/requirements`} /><ErrorBox message="This opportunity is closed, cancelled or its event date has passed, so it can no longer be edited." /></div>;
  }
  if (!id && !opts.data.can_post) {
    return <div className="container-fluid ar-page pt-page"><PageBand title="Post Opportunity" icon="bi-megaphone" backHref={`${CONSOLE_BASE}/requirements`} /><ProfileNeeded /></div>;
  }
  return <RequirementFormBody options={opts.data.options} defaults={opts.data.defaults} limits={opts.data.limits} existing={existing.data?.requirement ?? null} otpOn={opts.data.otp ?? { email: false, mobile: false }} />;
}

/** Token placeholder: the saved contact of a published opportunity (verified when it was posted). */
const VERIFIED_BEFORE = "verified-before";

function RequirementFormBody({ options: o, defaults, limits, existing, otpOn }: { options: Options; defaults: Record<string, string>; limits: Limits; existing: Requirement | null; otpOn: { email: boolean; mobile: boolean } }) {
  const router = useRouter();
  const initial = useMemo<FormState>(() => (existing ? fromRequirement(existing) : { ...EMPTY_FORM, ...defaults }), [existing, defaults]);
  const [f, setF] = useState<FormState>(initial);
  const initialSlots = useMemo(
    () => slotsFrom(existing, (id) => { const p = o.sub_art_forms.find((x) => String(x.id) === id)?.parent_id; return p === undefined ? undefined : String(p); }),
    [existing, o.sub_art_forms],
  );
  const [slots, setSlots] = useState<SlotForm[]>(initialSlots);
  const initialPicked = useMemo(() => existing?.selected_artists ?? [], [existing]);
  const [picked, setPicked] = useState<PickedArtist[]>(initialPicked);
  const [picking, setPicking] = useState(false);
  const [errors, setErrors] = useState<Record<string, string[]>>({});
  const [busy, setBusy] = useState(false);
  const [count, setCount] = useState<number | null>(null);
  const isDraft = !existing || existing.status === "draft";
  // Contact email / mobile OTP: needed to publish; a published opportunity's saved contacts count as verified.
  // Already verified: a published opportunity, or a draft saved after verifying (same email / mobile).
  const initialToken = (on: boolean, verified?: boolean) => (on && (!isDraft || verified) ? VERIFIED_BEFORE : "");
  const [emailToken, setEmailToken] = useState(() => initialToken(otpOn.email, existing?.contact_email_verified));
  const [mobileToken, setMobileToken] = useState(() => initialToken(otpOn.mobile, existing?.contact_mobile_verified));
  const resetOtp = () => { setEmailToken(initialToken(otpOn.email, existing?.contact_email_verified)); setMobileToken(initialToken(otpOn.mobile, existing?.contact_mobile_verified)); };
  const clearOtpError = (k: string) => setErrors((c) => { if (!c[k]) return c; const n = { ...c }; delete n[k]; return n; });
  const isPublic = f.visibility === "public";
  const set = (k: keyof FormState) => (v: string) => setF((c) => ({ ...c, [k]: v }));
  /** One date-time box, saved as separate date and time fields. */
  const setDateTime = (d: keyof FormState, t: keyof FormState) => (v: string) => setF((c) => ({ ...c, [d]: v.slice(0, 10), [t]: v.slice(11, 16) }));
  const err = (k: string) => errors[k]?.[0];
  const today = new Date().toISOString().slice(0, 10);

  const districts = o.districts.filter((d) => String(d.state_id) === f.state_id);
  const setSlot = (key: number, patch: Partial<SlotForm>) => setSlots((cur) => cur.map((s) => (s.key === key ? { ...s, ...patch } : s)));
  /** First error of a slot field, incl. per-item errors (slots.0.art_form_ids.1). */
  const slotErr = (i: number, field: string) =>
    errors[`slots.${i}.${field}`]?.[0] ?? errors[`slots_${i}_${field}`]?.[0] ?? Object.entries(errors).find(([k]) => k.startsWith(`slots.${i}.${field}.`))?.[1]?.[0];

  // Live "N artists match" preview (public opportunities): an artist matches if they fit any row.
  const filledSlots = slots.filter((s) => s.art_form_ids.length);
  const slotsKey = JSON.stringify(filledSlots.map((s) => ({ ...slotPayload(s), performers_needed: undefined })));
  const criteria = useMemo(() => {
    if (!isPublic || slotsKey === "[]" || (f.match_scope !== "india" && !f.state_id) || (f.match_scope === "district" && !f.district_id)) return null;
    return new URLSearchParams(Object.entries({
      slots: slotsKey, match_scope: f.match_scope, state_id: f.state_id, district_id: f.district_id,
    }).filter(([, v]) => v)).toString();
  }, [isPublic, slotsKey, f.match_scope, f.state_id, f.district_id]);

  useEffect(() => {
    let off = false;
    const t = window.setTimeout(async () => {
      if (!criteria) { setCount(null); return; }
      try {
        const res = await http.get<{ count: number }>(`/partner/requirements/match-count?${criteria}`);
        if (!off) setCount(res.data.count);
      } catch {
        if (!off) setCount(null);
      }
    }, 400);
    return () => { off = true; window.clearTimeout(t); };
  }, [criteria]);

  async function save(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();
    const submitter = (e.nativeEvent as SubmitEvent).submitter as HTMLButtonElement | null;
    const action = submitter?.value === "draft" ? "draft" : "publish";
    // Every rule is checked in the browser first; posting (or saving a published
    // opportunity) also needs the contact email / mobile OTP-verified.
    const missing: Record<string, string[]> = {};
    if (action === "publish") {
      if (otpOn.email && !emailToken) missing.contact_email_otp = ["Please verify the contact email with the OTP before publishing."];
      if (otpOn.mobile && !mobileToken) missing.contact_mobile_otp = ["Please verify the contact mobile number with the OTP before publishing."];
      if (!isPublic && isDraft && !picked.length) missing.artist_ids = ["Select at least one artist to send this invite-only opportunity to."];
    }
    if (!validateBeforeSubmit(e.currentTarget, setErrors, { extra: missing })) return;
    if (action === "publish" && isDraft) {
      const ok = await confirmAction("Publish this opportunity?", isPublic
        ? `${count ?? "Matching"} artist(s) will be emailed about it. You can still edit it afterwards; newly matching artists are emailed too.`
        : `The engagement request will be sent by email and SMS to: ${picked.map((p) => p.name).join(", ")}. Only invited artists can see it.`, "Yes, publish");
      if (!ok) return;
    }
    setBusy(true);
    setErrors({});
    const realToken = (t: string) => (t && t !== VERIFIED_BEFORE ? t : undefined);
    const body = {
      ...f, slots: slots.map(slotPayload), action, artist_ids: isPublic ? [] : picked.map((p) => p.id),
      contact_email_otp_token: realToken(emailToken), contact_mobile_otp_token: realToken(mobileToken),
    };
    try {
      const res = existing
        ? await http.put<Requirement>(`/partner/requirements/${existing.id}`, body)
        : await http.post<Requirement>("/partner/requirements", body);
      await success(res.message, action === "draft" ? "Saved" : "Published!");
      router.push(`${CONSOLE_BASE}/requirements/view?id=${res.data.id}`);
    } catch (ex) {
      if (ex instanceof ApiError && Object.keys(ex.errors).length) {
        setErrors(ex.errors);
        window.setTimeout(() => document.querySelector(".bk-form .text-danger, .bk-form .is-invalid")?.scrollIntoView({ behavior: "smooth", block: "center" }), 0);
      } else await failure(ex);
    } finally {
      setBusy(false);
    }
  }

  const strings = (xs: string[]) => xs.map((x) => ({ value: x, label: x }));

  return (
    <div className="container-fluid ap-page pt-form">
      {existing && !isDraft && (
        <div className="alert alert-light border"><i className="bi bi-info-circle me-2" />This opportunity is published. {isPublic ? "Saving re-checks the matching; artists who newly match are emailed." : "Invited artists stay on the list."}</div>
      )}
      <FormCard title={existing ? `Edit Opportunity ${existing.reference}` : "Post an Opportunity"} icon={existing ? "bi-pencil-square" : "bi-megaphone"} backHref={existing ? `${CONSOLE_BASE}/requirements/view?id=${existing.id}` : `${CONSOLE_BASE}/requirements`}>
      <form className="form-box pf-form ap-form bk-form" noValidate onSubmit={save} {...liveCheck(setErrors)}>
        <FormErrorNote errors={errors} />
        <section className="ap-section">
          <header className="ap-section-head"><i className="bi bi-calendar-event" aria-hidden="true" /><div><h2>Event Details</h2></div></header>
          <div className="row g-3">
            <div className="col-md-6"><TextInput name="title" label="Event / Opportunity Title" icon="bi-megaphone" required maxLength={200} placeholder="e.g. Folk evening for hotel guests" value={f.title} onChange={set("title")} error={err("title")} /></div>
            <div className="col-md-6"><SelectInput name="programme_type" label="Event Category" icon="bi-tags" required value={f.programme_type} onChange={set("programme_type")} options={strings(o.programme_types)} placeholder="Select" error={err("programme_type")} /></div>
            <div className="col-md-6">
              <TextInput name="event_start" label="Event Start Date and Time" type="datetime-local" icon="bi-calendar-event" required min={`${today}T00:00`} max="9999-12-31T23:59"
                value={dateTimeValue(f.event_date, f.event_time, "00:00")} onChange={setDateTime("event_date", "event_time")} error={err("event_start") ?? err("event_date") ?? err("event_time")} help="Choose when the event begins." />
            </div>
            <div className="col-md-6">
              <TextInput name="event_end" label="Event End Date and Time" type="datetime-local" icon="bi-calendar-check" min={f.event_date ? dateTimeValue(f.event_date, f.event_time, "00:00") : `${today}T00:00`} max="9999-12-31T23:59"
                value={dateTimeValue(f.event_end_date || (f.end_time ? f.event_date : ""), f.end_time, "23:59")} onChange={setDateTime("event_end_date", "end_time")} error={err("event_end") ?? err("event_end_date") ?? err("end_time")} help="For multi-day events, pick the last day and time." />
            </div>
            <div className="col-md-6"><TextInput name="duration" label="Performance Duration" icon="bi-hourglass-split" maxLength={100} placeholder="e.g. 45 minutes" value={f.duration} onChange={set("duration")} error={err("duration")} /></div>
            <div className="col-md-6"><SelectInput name="audience_size" label="Expected Audience" icon="bi-people" value={f.audience_size} onChange={set("audience_size")} options={strings(o.audience_sizes)} placeholder="Select" error={err("audience_size")} /></div>
            <div className="col-md-6"><TextInput name="budget" label="Honorarium Offered (Mutually agreed amount)" icon="bi-currency-rupee" maxLength={150} placeholder="e.g. Rs 25,000 + travel" value={f.budget} onChange={set("budget")} error={err("budget")} help="Settled directly with the artist." /></div>
            <div className="col-md-6"><TextInput name="respond_by" label="Last Date to Respond" type="date" icon="bi-calendar-check" min={today} max={f.event_date || undefined} value={f.respond_by} onChange={set("respond_by")} error={err("respond_by")} /></div>
          </div>
        </section>

        <section className="ap-section">
          <header className="ap-section-head"><i className="bi bi-geo-alt" aria-hidden="true" /><div><h2>Venue</h2></div></header>
          <div className="row g-3">
            <div className="col-md-6"><TextInput name="venue" label="Venue" icon="bi-building" required maxLength={255} placeholder="Enter Venue complete Address" value={f.venue} onChange={set("venue")} error={err("venue")} /></div>
            <div className="col-md-6">
              <TextInput name="venue_map_url" label="Venue Google Location" icon="bi-pin-map" type="url" maxLength={500} placeholder="https://maps.app.goo.gl/…" value={f.venue_map_url} onChange={set("venue_map_url")} error={err("venue_map_url")}
                help={<>In Google Maps open the venue, tap <b>Share</b> and paste the link here.{isWebUrl(f.venue_map_url) && !err("venue_map_url") && <> <a href={f.venue_map_url} target="_blank" rel="noopener noreferrer">Open link</a></>}</>} />
            </div>
            <div className="col-md-6">
              <SelectInput name="state_id" label="State / UT" icon="bi-map" required value={f.state_id} onChange={(v) => setF((c) => ({ ...c, state_id: v, district_id: "" }))} options={toOptions(o.states)} placeholder="Select State / UT" error={err("state_id")} />
            </div>
            <div className="col-md-6">
              <SelectInput name="district_id" label="District" icon="bi-geo" required={isPublic && f.match_scope === "district"} value={f.district_id} onChange={set("district_id")} options={toOptions(districts)}
                placeholder={f.state_id ? "Select district" : "Select State / UT first"} disabled={!f.state_id} error={err("district_id")} />
            </div>
            <div className="col-md-6"><TextInput name="city" label="City / Town" icon="bi-buildings" required maxLength={100} value={f.city} onChange={set("city")} error={err("city")} /></div>
          </div>
        </section>

        <section className="ap-section">
          <header className="ap-section-head"><i className="bi bi-palette" aria-hidden="true" /><div><h2>Artist Requirement</h2><p>Add one entry per artist / group you need for this event. Only verified Artist / Group accounts are notified or can be invited.</p></div></header>
          {err("slots") && <div className="alert alert-danger py-2">{err("slots")}</div>}
          {slots.map((s, i) => {
            // Sub categories of the selected art forms, in the order the art forms were picked.
            const artForm = s.art_form_ids[0] ?? "";
            const subOptions: Option[] = toOptions(o.sub_art_forms.filter((x) => String(x.parent_id) === artForm));
            const vocalOf = (ids: string[]) => o.sub_art_forms.some((x) => ids.includes(String(x.id)) && isVocalSub(x.name));
            const vocal = vocalOf(s.sub_art_form_ids);
            const id = (field: string) => `slots_${i}_${field}`;
            return (
              <div key={s.key} className="bk-slot" role="group" aria-label={`Artist / Group ${i + 1}`}>
                <div className="bk-slot-head">
                  <h3>Artist / Group {i + 1}</h3>
                  {slots.length > 1 && (
                    <button type="button" className="btn btn-sm btn-outline-danger" onClick={() => setSlots((cur) => cur.filter((x) => x.key !== s.key))} aria-label={`Remove Artist / Group ${i + 1}`}>
                      <i className="bi bi-trash me-1" aria-hidden="true" />Remove
                    </button>
                  )}
                </div>
                <div className="row g-3">
                  <div className="col-md-6">
                    <SelectInput searchable name={id("art_form_ids")} label="Art Form Required" icon="bi-grid" required value={artForm}
                      onChange={(v) => setSlot(s.key, v === artForm ? { art_form_ids: v ? [v] : [] } : { art_form_ids: v ? [v] : [], sub_art_form_ids: [], language_id: "" })}
                      options={toOptions(o.art_forms)} placeholder="Select art form" error={slotErr(i, "art_form_ids")} />
                  </div>
                  <div className="col-md-6">
                    <MultiSelect searchable name={id("sub_art_form_ids")} label="Sub Art Form" icon="bi-music-note-beamed" value={s.sub_art_form_ids}
                      onChange={(v) => setSlot(s.key, vocalOf(v) ? { sub_art_form_ids: v } : { sub_art_form_ids: v, language_id: "" })} options={subOptions}
                      placeholder={!s.art_form_ids.length ? "Select art form first" : subOptions.length ? "Any sub art form" : "No sub art forms"}
                      error={slotErr(i, "sub_art_form_ids")} />
                  </div>
                  <div className="col-md-6">
                    <SelectInput name={id("artist_type")} label="Artist Type" icon="bi-person-badge" value={s.artist_type} onChange={(v) => setSlot(s.key, v === INDIVIDUAL ? { artist_type: v, performers_needed: "" } : { artist_type: v })}
                      options={o.artist_types} placeholder="Any – artist, group or institute" error={slotErr(i, "artist_type")} />
                  </div>
                  {vocal && (
                    <div className="col-md-6">
                      <SelectInput name={id("language_id")} label="Performance Language" icon="bi-translate" value={s.language_id} onChange={(v) => setSlot(s.key, { language_id: v })}
                        options={toOptions(o.languages)} placeholder="Any language" error={slotErr(i, "language_id")} help="For Hindustani / Carnatic Vocal." />
                    </div>
                  )}
                  {s.artist_type !== INDIVIDUAL && <div className="col-md-6">
                    <TextInput name={id("performers_needed")} label="Number of Artists Required" icon="bi-person-plus" inputMode="numeric" value={s.performers_needed}
                      onChange={(v) => setSlot(s.key, { performers_needed: v.replace(/\D/g, "").slice(0, 3) })} error={slotErr(i, "performers_needed")} />
                  </div>}
                </div>
              </div>
            );
          })}
          <div className="mb-3">
            <button type="button" className="border-btn rounded-2" onClick={() => setSlots((cur) => [...cur, newSlot()])} disabled={slots.length >= limits.slots}>
              <i className="bi bi-plus-circle me-2" aria-hidden="true" />Add Artist / Group
            </button>
            {slots.length >= limits.slots && <small className="text-muted ms-2">Up to {limits.slots} per event.</small>}
          </div>
          <div className="row g-3">
            <div className="col-12"><TextArea name="artist_requirements" label="Any Specific Instructions" rows={3} maxLength={3000} placeholder="Experience, team size, costumes, instruments…" value={f.artist_requirements} onChange={set("artist_requirements")} error={err("artist_requirements")} /></div>
          </div>
        </section>

        <section className="ap-section">
          <header className="ap-section-head"><i className="bi bi-broadcast" aria-hidden="true" /><div><h2>Who Should See It</h2></div></header>
          <div className="row g-3">
            <div className="col-12">
              <div className="ap-radios" role="radiogroup" aria-label="Visibility">
                {o.visibility.map((s) => (
                  <label key={String(s.value)} className={`ap-chip${f.visibility === s.value ? " on" : ""}`}>
                    <input type="radio" name="visibility" value={String(s.value)} checked={f.visibility === s.value} onChange={() => set("visibility")(String(s.value))} />
                    {s.label}
                  </label>
                ))}
              </div>
              {err("visibility") && <small className="text-danger d-block">{err("visibility")}</small>}
            </div>
            {isPublic ? (
              <>
                <div className="col-12">
                  <span className="form-label fw-bold mb-2 d-block">Notify Artists From <sup className="text-danger">*</sup></span>
                  <div className="ap-radios" role="radiogroup" aria-label="Notify artists from">
                    {o.scopes.map((s) => (
                      <label key={String(s.value)} className={`ap-chip${f.match_scope === s.value ? " on" : ""}`}>
                        <input type="radio" name="match_scope" value={String(s.value)} checked={f.match_scope === s.value} onChange={() => set("match_scope")(String(s.value))} />
                        {s.label}
                      </label>
                    ))}
                  </div>
                  {err("match_scope") && <small className="text-danger d-block">{err("match_scope")}</small>}
                </div>
                <div className="col-12">
                  <div className={`bk-match-preview${count === 0 ? " none" : ""}`} aria-live="polite">
                    <i className="bi bi-people-fill" aria-hidden="true" />
                    {criteria === null ? "Choose the art form and location to see how many artists match." : count === null ? "Checking matching artists…" : count === 0
                      ? "No verified artists match these criteria yet. Try a wider location or fewer filters, or make it invite only."
                      : <><b>{count}</b>&nbsp;verified artist{count === 1 ? "" : "s"} match{count === 1 ? "es" : ""} and will be emailed when you publish.</>}
                  </div>
                </div>
              </>
            ) : (
              <div className="col-12">
                <span className="form-label fw-bold mb-2 d-block">Send To (Preferred Artists){isDraft && <sup className="text-danger"> *</sup>}</span>
                <div className={`pk-picked${err("artist_ids") ? " border-danger" : ""}`} aria-live="polite">
                  {picked.length ? picked.map((p) => (
                    <span key={p.id} className="pk-chip">
                      {p.name}
                      <button type="button" aria-label={`Remove ${p.name}`} onClick={() => setPicked((cur) => cur.filter((x) => x.id !== p.id))}><i className="bi bi-x" aria-hidden="true" /></button>
                    </span>
                  )) : <span className="text-muted small">No artist selected yet.</span>}
                  <button type="button" className="border-btn rounded-2 py-1 px-3 ms-auto" onClick={() => setPicking(true)}>
                    <i className="bi bi-person-plus me-1" aria-hidden="true" />{picked.length ? "Change Artists" : "Select Artists"}
                  </button>
                </div>
                {err("artist_ids") && <small className="text-danger d-block">{err("artist_ids")}</small>}
                <small className="text-muted d-block mt-1">
                  <i className="bi bi-send-check me-1" aria-hidden="true" />
                  Select your preferred artist or up to {limits.selected_artists} artists. On publishing, they are sent the engagement request by email and SMS.
                  You can invite more later from <b>Search Artists</b> or <b>Shortlisted Artists</b>.
                </small>
              </div>
            )}
          </div>
        </section>

        <section className="ap-section">
          <header className="ap-section-head"><i className="bi bi-card-text" aria-hidden="true" /><div><h2>About the Event &amp; Instructions</h2></div></header>
          <div className="row g-3">
            <div className="col-12"><TextArea name="description" label="About the Event" required rows={5} maxLength={5000} value={f.description} onChange={set("description")} error={err("description")} /></div>
            <div className="col-md-6"><TextArea name="technical_requirements" label="Technical Requirements" rows={3} maxLength={3000} placeholder="Stage size, sound, lighting…" value={f.technical_requirements} onChange={set("technical_requirements")} error={err("technical_requirements")} /></div>
            <div className="col-md-6"><TextArea name="additional_instructions" label="Additional Instructions" rows={3} maxLength={3000} placeholder="Reporting time, dress code, travel and stay…" value={f.additional_instructions} onChange={set("additional_instructions")} error={err("additional_instructions")} /></div>
          </div>
        </section>

        <section className="ap-section">
          <header className="ap-section-head"><i className="bi bi-telephone" aria-hidden="true" /><div><h2>Contact Details</h2><p>Shown to the artists who receive this opportunity.</p></div></header>
          <div className="row g-3">
            <div className="col-md-6"><TextInput name="contact_name" label="Contact Person" icon="bi-person" required maxLength={150} value={f.contact_name} onChange={set("contact_name")} error={err("contact_name")} /></div>
            <div className="col-md-6 otp-console">
              {otpOn.mobile ? (
                <OtpField channel="mobile" name="contact_mobile" label="Mobile" endpoint="/partner/requirements/otp" doneText="You can now publish the opportunity."
                  value={f.contact_mobile} onValueChange={(v) => { set("contact_mobile")(v); if (mobileToken) setMobileToken(""); }}
                  token={mobileToken} onToken={(t) => { setMobileToken(t); clearOtpError("contact_mobile_otp"); }}
                  valueError={err("contact_mobile")} otpError={err("contact_mobile_otp")} />
              ) : (
                <TextInput name="contact_mobile" label="Mobile" icon="bi-phone" required inputMode="numeric" maxLength={10} pattern="[6-9][0-9]{9}" title="Enter a valid 10-digit Indian mobile number." value={f.contact_mobile} onChange={(v) => set("contact_mobile")(v.replace(/\D/g, "").slice(0, 10))} error={err("contact_mobile")} />
              )}
            </div>
            <div className="col-md-6 otp-console">
              {otpOn.email ? (
                <OtpField channel="email" name="contact_email" label="Email" endpoint="/partner/requirements/otp" doneText="You can now publish the opportunity."
                  value={f.contact_email} onValueChange={(v) => { set("contact_email")(v); if (emailToken) setEmailToken(""); }}
                  token={emailToken} onToken={(t) => { setEmailToken(t); clearOtpError("contact_email_otp"); }}
                  valueError={err("contact_email")} otpError={err("contact_email_otp")} />
              ) : (
                <TextInput name="contact_email" label="Email" icon="bi-envelope" type="email" required maxLength={191} value={f.contact_email} onChange={set("contact_email")} error={err("contact_email")} />
              )}
            </div>
            {(otpOn.email || otpOn.mobile) && (
              <div className="col-12"><small className="text-muted"><i className="bi bi-shield-check me-1" aria-hidden="true" />The contact {otpOn.email && otpOn.mobile ? "mobile and email are" : otpOn.mobile ? "mobile is" : "email is"} verified with an OTP before the opportunity is published. Saving a draft does not need it.</small></div>
            )}
          </div>
        </section>

        <div className="ap-actions">
          <button type="button" className="border-btn rounded-2" disabled={busy} onClick={() => { setF(initial); setSlots(initialSlots); setPicked(initialPicked); resetOtp(); setErrors({}); }}>Reset</button>
          {isDraft && <button type="submit" value="draft" className="border-btn rounded-2" disabled={busy}><i className="bi bi-save me-2" />Save as Draft</button>}
          <button type="submit" value="publish" className="cms-btn rounded-2" disabled={busy}>
            {busy ? <span className="spinner-border spinner-border-sm me-2" aria-hidden="true" /> : <i className={`bi ${isDraft ? "bi-send" : "bi-check2"} me-2`} />}
            {isDraft ? (isPublic ? "Publish & Notify Artists" : "Publish") : "Save Changes"}
          </button>
        </div>
      </form>
      </FormCard>
      {picking && (
        <ArtistPickerDialog selected={picked} max={limits.selected_artists} artForm={slots[0]?.art_form_ids[0] ?? ""} onClose={() => setPicking(false)}
          onDone={(list) => { setPicked(list); setPicking(false); setErrors((c) => { if (!c.artist_ids) return c; const n = { ...c }; delete n.artist_ids; return n; }); }} />
      )}
    </div>
  );
}

/** /partner/requirements/view?id= */
export function RequirementView() {
  const id = useSearchParams().get("id");
  if (!id) return <div className="container-fluid ar-page pt-page"><PageBand title="Opportunity" icon="bi-megaphone" backHref={`${CONSOLE_BASE}/requirements`} /><ErrorBox message="No opportunity selected." /></div>;
  return (
    <div className="container-fluid ar-page ar-page-full pt-page">
      <PageBand title="Opportunity" icon="bi-megaphone" subtitle="Event details, artist responses, bookings and event media." backHref={`${CONSOLE_BASE}/requirements`} />
      <RequirementViewBody id={id} />
    </div>
  );
}

/** View button of My Opportunities: the same details in a popup. */
function RequirementViewDialog({ id, onClose, onChanged }: { id: number; onClose: () => void; onChanged: () => void }) {
  return (
    <FormDialog title="Opportunity" icon="bi-megaphone" size="xl" onClose={onClose}>
      {/* Links (Edit, Invite Artists, artist profile) open another page: close the popup with them. */}
      <div className="ar-page bk-view-pop pt-page" onClickCapture={(e) => { if ((e.target as HTMLElement).closest("a[href^='/']")) onClose(); }}>
        <RequirementViewBody id={String(id)} onChanged={onChanged} />
      </div>
    </FormDialog>
  );
}

/** Opportunity details, artists & responses, bookings, feedback and event media (partner). */
function RequirementViewBody({ id, onChanged }: { id: string; onChanged?: () => void }) {
  const api = useApiData<{ requirement: Requirement; matches: MatchRow[]; media: Media[]; editable: boolean }>(`/partner/requirements/${encodeURIComponent(id)}`);
  const { data, error, loading, setData } = api;
  /** After a change: refresh this view and the list behind the popup. */
  const reload = () => { api.reload(); onChanged?.(); };
  const [booking, setBooking] = useState<MatchRow | null>(null);
  const [feedback, setFeedback] = useState<MatchRow | null>(null);

  async function status(action: "close" | "cancel" | "reopen") {
    if (!data) return;
    let reason: string | null = null;
    if (action === "cancel") {
      reason = await promptText("Cancel this opportunity?", "Reason (sent to booked artists)", true);
      if (reason === null) return;
    } else if (action === "close") {
      reason = await promptText("Close this opportunity?", "Optional note (e.g. all slots filled)", false);
      if (reason === null) return;
    } else if (!(await confirmAction("Reopen this opportunity?", "Artists will be able to respond again.", "Yes, reopen"))) return;
    try {
      const res = await http.post(`/partner/requirements/${data.requirement.id}/status`, { action, reason: reason || null });
      await success(res.message, ...STATUS_RESULT[action]);
      reload();
    } catch (e) {
      await failure(e);
    }
  }

  async function updateBooking(m: MatchRow, s: "completed" | "cancelled") {
    if (!data) return;
    let remarks: string | null = null;
    if (s === "cancelled") {
      remarks = await promptText(`Cancel booking of ${m.name}?`, "Reason (sent to the artist)", true);
      if (remarks === null) return;
    } else if (!(await confirmAction("Mark as completed?", `${m.name} performed at the event.`, "Yes, completed"))) return;
    try {
      const res = await http.patch(`/partner/requirements/${data.requirement.id}/matches/${m.match_id}/booking`, { status: s, remarks });
      await success(res.message, s === "completed" ? "Completed!" : "Cancelled!", s === "completed" ? "success" : "alert");
      reload();
    } catch (e) {
      await failure(e);
    }
  }

  const r = data?.requirement;
  return (
    <>
      <ErrorBox message={error} />
      {loading && !data ? <Loader /> : r && data && (
        <>
          <section className="oh-card ar-hero compact">
            <div className="flex-grow-1 min-w-0">
              <div className="d-flex flex-wrap align-items-center gap-2">
                <h2 className="ar-hero-name">{r.title}</h2>
                <ReqBadge r={r} />
                {r.visibility === "invite_only" && <span className="badge bg-info text-dark">Invite only</span>}
              </div>
              <div className="ar-hero-meta">
                <span><i className="bi bi-hash" /> {r.reference}</span>
                <span><i className="bi bi-calendar-event" /> {dateRange(r)}{r.event_time ? `, ${timeRange(r)}` : ""}</span>
                <span><i className="bi bi-geo-alt" /> {place(r)}</span>
              </div>
              {r.close_reason && <div className="small mt-1 text-muted">Note: {r.close_reason}</div>}
            </div>
            <div className="d-flex flex-wrap gap-2">
              {r.live && <Link href={`${CONSOLE_BASE}/find-artists?requirement=${r.id}`} className="cms-btn rounded-2 py-2 px-3"><i className="bi bi-send-plus me-1" />Invite Artists</Link>}
              {data.editable && <Link href={`${CONSOLE_BASE}/requirements/edit?id=${r.id}`} className="border-btn rounded-2 py-2 px-3"><i className="bi bi-pencil-square me-1" />Edit</Link>}
              {r.live && <button type="button" className="btn btn-outline-secondary rounded-2" onClick={() => status("close")}><i className="bi bi-lock me-1" />Close</button>}
              {r.status === "closed" && <button type="button" className="btn btn-outline-success rounded-2" onClick={() => status("reopen")}><i className="bi bi-unlock me-1" />Reopen</button>}
              {(r.live || r.status === "closed") && <button type="button" className="btn btn-outline-danger rounded-2" onClick={() => status("cancel")}><i className="bi bi-x-circle me-1" />Cancel Event</button>}
            </div>
          </section>

          {r.status === "draft" ? (
            <div className="alert alert-warning d-flex flex-wrap align-items-center gap-2">
              <i className="bi bi-pencil-square" /> <span className="flex-grow-1">This is a draft. {r.visibility === "public" ? "Artists are matched and emailed when you publish it." : "Publish it, then send engagement requests."}</span>
              <Link href={`${CONSOLE_BASE}/requirements/edit?id=${r.id}`} className="cms-btn rounded-2 py-1 px-3">Edit &amp; Publish</Link>
            </div>
          ) : r.stats && (
            <div className="ar-kpis">
              <Kpi icon="bi-people" label="Artists Reached" value={r.stats.matched} />
              <Kpi icon="bi-send-check" label="Requests Sent" value={r.stats.invited} />
              <Kpi icon="bi-hand-thumbs-up" label="Accepted / Interested" value={r.stats.interested} tone="ok" />
              <Kpi icon="bi-calendar2-check" label="Booked" value={r.stats.booked} tone="warn" />
            </div>
          )}

          {r.status !== "draft" && (
            <Panel icon="bi-people" title="Artists & Responses">
              <p className="small text-muted">Contact details appear once an artist accepts your request or says they are interested. Confirm the programme on call or by email, then use <b>Record Booking</b>.</p>
              <MatchTable rows={data.matches} mode="partner" live={r.live} onBook={setBooking} onUpdate={updateBooking} onFeedback={setFeedback} />
            </Panel>
          )}
          {r.status !== "draft" && <MediaPanel requirementId={r.id} items={data.media} onChange={(media) => setData({ ...data, media })} />}
          <div className="row g-3">
            <div className="col-12"><RequirementDetails r={r} /></div>
          </div>
          {booking && <BookingDialog match={booking} requirementId={r.id} onClose={() => setBooking(null)} onSaved={() => { setBooking(null); reload(); }} />}
          {feedback && <FeedbackDialog match={feedback} requirement={r} onClose={() => setFeedback(null)} onSaved={() => { setFeedback(null); reload(); }} />}
        </>
      )}
    </>
  );
}

// ======================================================= artist / group / institute

type OppItem = {
  requirement: Pick<Requirement, "id" | "reference" | "title" | "status" | "status_label" | "live" | "organisation" | "organisation_type" | "organisation_verified" | "event_date" | "event_end_date" | "event_time" | "end_time" | "venue" | "city" | "budget" | "respond_by" | "programme_type">;
  mine: MatchState;
};
export type OppTab = "open" | "requests" | "bookings" | "saved" | "history";
type OppList = {
  items: OppItem[]; meta: Meta; counts: Record<OppTab | "all", number>;
  /** Filter lists (tab "open" only). */
  options?: { states: IdName[]; art_forms: IdName[] };
};

const OPP_PAGES: Record<OppTab, { title: string; icon: string; intro: string; empty: string }> = {
  open: {
    title: "Find Opportunities", icon: "bi-search",
    intro: "Engagement Partners (hotels, event and festival organisers, corporates, cultural institutions, government departments) post opportunities. Those that fit your art form and location appear here and are emailed to you.",
    empty: "No open opportunities right now. Keep your profile complete and up to date so partners can find you.",
  },
  requests: {
    title: "Booking Requests", icon: "bi-envelope-open",
    intro: "Engagement requests sent to you directly by partners who viewed your profile. Accept or decline each request; the partner then confirms the booking with you by phone or email.",
    empty: "No pending booking requests.",
  },
  bookings: {
    title: "Confirmed Performances", icon: "bi-calendar2-check",
    intro: "Bookings the partner has confirmed with you. Keep in touch with the contact person for the programme details.",
    empty: "No confirmed performances yet.",
  },
  saved: { title: "Saved Opportunities", icon: "bi-bookmark-heart", intro: "Opportunities you saved to look at later.", empty: "You have not saved any opportunity." },
  history: {
    title: "Engagement History", icon: "bi-clock-history",
    intro: "Completed and cancelled bookings and past opportunities you responded to, with the partner's feedback.",
    empty: "No engagement history yet.",
  },
};

/** /artist/opportunities, /artist/booking-requests, /artist/performances, /artist/saved-opportunities, /artist/engagement-history */
export function OpportunityList({ tab = "open" }: { tab?: OppTab }) {
  const [page, setPage] = useState(1);
  const [filters, setFilters] = useState<OppFilters>(NO_FILTERS);
  const filtered = Object.values(filters).some(Boolean);
  const qs = new URLSearchParams(Object.entries({ tab, page: String(page), ...filters }).filter(([, v]) => v));
  const { data, error, loading } = useApiData<OppList>(`/artist/opportunities?${qs}`);
  const meta = OPP_PAGES[tab];

  return (
    <div className="container-fluid ar-page ar-page-full pt-page">
      <PageBand title={meta.title} icon={meta.icon} subtitle={meta.intro}>
        {data && tab !== "requests" && <Link href={`${CONSOLE_BASE}/booking-requests`} className="pf-shell-back">Requests <b className="pt-band-count">{data.counts.requests}</b></Link>}
        {data && tab !== "bookings" && <Link href={`${CONSOLE_BASE}/performances`} className="pf-shell-back">Confirmed <b className="pt-band-count">{data.counts.bookings}</b></Link>}
      </PageBand>
      {tab === "open" && <OpportunityFilterBar options={data?.options} placeholder="Title, partner, venue or city" onApply={(f) => { setFilters(f); setPage(1); }} />}
      <ErrorBox message={error} />
      {loading && !data ? <Loader /> : !data?.items.length ? (
        <div className="ar-empty">
          <i className="bi bi-inbox" aria-hidden="true" />
          <p>{filtered ? "No opportunities match your search. Change or reset the filters and try again." : meta.empty}</p>
          {tab === "open" && !filtered && <Link href={`${CONSOLE_BASE}/profile`} className="cms-btn rounded-2 py-2 px-3">Update My Profile</Link>}
        </div>
      ) : (
        <>
          <div className="bk-cards">
            {data.items.map(({ requirement: r, mine: m }) => (
              <Link key={r.id} href={`${CONSOLE_BASE}/opportunities/view?id=${r.id}`} className="bk-card">
                <div className="d-flex justify-content-between gap-2 align-items-start">
                  <h3>{r.title}</h3>
                  {m.booking_status ? <span className={`badge ${BOOKING_BADGE[m.booking_status]}`}>{m.booking_label}</span>
                    : !r.live ? <span className="badge bg-secondary">{r.status === "cancelled" ? "Cancelled" : "Closed"}</span>
                    : m.invited && m.interest === "pending" ? <span className="badge bg-info text-dark">Request</span>
                    : <span className={`badge ${INTEREST_BADGE[m.interest]}`}>{m.interest === "pending" ? "New" : m.interest_label}</span>}
                </div>
                <div className="bk-card-org">
                  <i className="bi bi-building" aria-hidden="true" /> {r.organisation}
                  {r.organisation_verified && <i className="bi bi-patch-check-fill text-success ms-1" title="Verified partner" aria-label="Verified partner" />}
                </div>
                <ul>
                  <li><i className="bi bi-calendar-event" aria-hidden="true" /> {dateRange(r)}{r.event_time ? `, ${timeRange(r)}` : ""}</li>
                  <li><i className="bi bi-geo-alt" aria-hidden="true" /> {[r.venue, r.city].filter(Boolean).join(", ")}</li>
                  {r.programme_type && <li><i className="bi bi-tags" aria-hidden="true" /> {r.programme_type}</li>}
                  {r.budget && <li><i className="bi bi-currency-rupee" aria-hidden="true" /> {r.budget}</li>}
                  {r.respond_by && r.live && !m.booking_status && <li className="text-danger"><i className="bi bi-alarm" aria-hidden="true" /> Respond by {formatDate(r.respond_by)}</li>}
                  {m.rating && <li><Stars value={m.rating} /></li>}
                </ul>
                <span className="bk-card-link">{m.saved && <i className="bi bi-bookmark-fill me-1" aria-label="Saved" />}View details <i className="bi bi-arrow-right" aria-hidden="true" /></span>
              </Link>
            ))}
          </div>
          <div className="d-flex justify-content-end mt-3">
            <Pagination current={data.meta.current_page} pages={data.meta.last_page} onPage={setPage} />
          </div>
        </>
      )}
    </div>
  );
}

/** /artist/opportunities/view?id= (opportunity id) */
export function OpportunityView() {
  const id = useSearchParams().get("id");
  const { data, error, loading, setData } = useApiData<{ requirement: Requirement; mine: MatchState; media: Media[]; can_respond: boolean }>(id ? `/artist/opportunities/${encodeURIComponent(id)}` : null);
  const [note, setNote] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);

  async function respond(interest: "interested" | "not_available") {
    if (!data) return;
    if (interest === "not_available" && data.mine.invited
      && !(await confirmAction("Decline this request?", "The partner will be informed that you are not available.", "Yes, decline", "warning"))) return;
    setBusy(true);
    try {
      const res = await http.post<MatchState>(`/artist/opportunities/${data.requirement.id}/interest`, { interest, note: (note ?? data.mine.interest_note ?? "") || null });
      await success(res.message, "Response saved");
      setData({ ...data, mine: res.data });
    } catch (e) {
      await failure(e);
    } finally {
      setBusy(false);
    }
  }

  async function toggleSave() {
    if (!data) return;
    try {
      const res = await http.post<MatchState>(`/artist/opportunities/${data.requirement.id}/save`, { saved: !data.mine.saved });
      setData({ ...data, mine: res.data });
    } catch (e) {
      await failure(e);
    }
  }

  if (!id) return <div className="container-fluid ar-page pt-page"><PageBand title="Opportunity" icon="bi-megaphone" backHref={`${CONSOLE_BASE}/opportunities`} /><ErrorBox message="No opportunity selected." /></div>;
  const r = data?.requirement;
  const m = data?.mine;
  return (
    <div className="container-fluid ar-page ar-page-full pt-page">
      <PageBand title={m?.invited ? "Engagement Request" : "Opportunity"} icon={m?.invited ? "bi-envelope-open" : "bi-megaphone"}
        subtitle="Event details, the partner's contact and your response." backHref={m?.invited && !m.booking_status ? `${CONSOLE_BASE}/booking-requests` : `${CONSOLE_BASE}/opportunities`} />
      <ErrorBox message={error} />
      {loading && !data ? <Loader /> : r && m && data && (
        <>
          <section className="oh-card ar-hero compact">
            <div className="flex-grow-1 min-w-0">
              <div className="d-flex flex-wrap align-items-center gap-2">
                <h2 className="ar-hero-name">{r.title}</h2>
                {m.invited && <span className="badge bg-info text-dark">Request for you</span>}
                {!r.live && !m.booking_status && <span className="badge bg-secondary">{r.status === "cancelled" ? "Cancelled" : "Closed"}</span>}
              </div>
              <div className="ar-hero-meta">
                <span><i className="bi bi-building" /> {r.organisation}{r.organisation_verified && <i className="bi bi-patch-check-fill text-success ms-1" title="Verified partner" aria-label="Verified partner" />}</span>
                <span><i className="bi bi-calendar-event" /> {dateRange(r)}</span>
                <span><i className="bi bi-geo-alt" /> {place(r)}</span>
              </div>
            </div>
            <button type="button" className={`border-btn rounded-2 py-2 px-3${m.saved ? " active" : ""}`} onClick={toggleSave} aria-pressed={m.saved}>
              <i className={`bi ${m.saved ? "bi-bookmark-fill" : "bi-bookmark"} me-1`} />{m.saved ? "Saved" : "Save"}
            </button>
          </section>

          {m.invited && m.invite_message && (
            <div className="alert alert-info"><i className="bi bi-chat-quote me-2" /><b>Message from the partner:</b> {m.invite_message}</div>
          )}

          <div className="row g-3">
            <div className="col-lg-8">
              <RequirementDetails r={r} showContact={false} />
              {(m.booking_status === "confirmed" || m.booking_status === "completed") && (
                <Panel icon="bi-images" title="Event Photos & Videos"><MediaGallery items={data.media} /></Panel>
              )}
            </div>
            <div className="col-lg-4">
              {m.booking_status && (
                <section className={`oh-card oh-panel ar-panel bk-booking-card ${m.booking_status}`}>
                  <h2 className="h6 fw-bold"><i className="bi bi-calendar2-check me-2" />{m.booking_label}</h2>
                  {m.confirmed_via_label && <p className="mb-1 small">Confirmed via {m.confirmed_via_label} on {formatDate(m.confirmed_on)}</p>}
                  {m.agreed_fee && <p className="mb-1 small">Agreed honorarium: <b>{m.agreed_fee}</b></p>}
                  {m.booking_remarks && <p className="mb-0 small text-muted">{m.booking_remarks}</p>}
                  {m.completed_by === "auto" && <p className="mb-0 small text-muted">Marked completed automatically (no feedback within {m.feedback_days ?? 3} days of the event).</p>}
                </section>
              )}
              {/* After the event: both sides answer "did the performance take place?" and rate each other. */}
              {m.feedback_open && <ArtistFeedbackPanel key={m.artist_feedback_at ?? "new"} requirement={r} mine={m} onSaved={(mine) => setData({ ...data, mine })} />}
              {(m.rating || m.feedback_at) && (
                <Panel icon="bi-star" title="Partner Feedback">
                  {m.partner_performed === false
                    ? <p className="mb-1"><i className="bi bi-x-circle text-danger me-1" />The organiser reported that the performance did not take place.</p>
                    : m.rating ? <Stars value={m.rating} /> : null}
                  {m.feedback && <p className="mb-0 mt-2 bk-pre">{m.feedback}</p>}
                </Panel>
              )}
              <Panel icon="bi-chat-square-text" title="Your Response">
                <p className="mb-2">Current: <span className={`badge ${INTEREST_BADGE[m.interest]}`}>{m.interest_label}</span></p>
                {data.can_respond && m.interest === "interested" ? (
                  // Already accepted: no Accept button; the artist can still withdraw before the booking is confirmed.
                  <>
                    <p className="small mb-2"><i className="bi bi-check2-circle text-success me-1" aria-hidden="true" />
                      {m.invited ? "You accepted this request." : "You told the partner you are interested."} The partner will confirm the booking with you by phone or email.</p>
                    {m.interest_note && <p className="small bk-pre text-muted mb-3">“{m.interest_note}”</p>}
                    <button type="button" className="border-btn rounded-2 py-2 px-3" disabled={busy} onClick={() => respond("not_available")}>
                      {m.invited ? "Decline" : "Not Available"}
                    </button>
                  </>
                ) : data.can_respond ? (
                  <>
                    <TextArea name="note" label="Message to the partner (optional)" rows={3} maxLength={1000}
                      placeholder="Your availability, team size, honorarium expectation…" value={note ?? m.interest_note ?? ""} onChange={setNote} />
                    <div className="d-flex flex-wrap gap-2 mt-3">
                      <button type="button" className="cms-btn rounded-2 py-2 px-3" disabled={busy} onClick={() => respond("interested")}>
                        <i className="bi bi-hand-thumbs-up me-1" />{m.invited ? "Accept Request" : "I'm Interested"}
                      </button>
                      {m.interest !== "not_available" && (
                        <button type="button" className="border-btn rounded-2 py-2 px-3" disabled={busy} onClick={() => respond("not_available")}>
                          {m.invited ? "Decline" : "Not Available"}
                        </button>
                      )}
                    </div>
                  </>
                ) : (
                  <p className="small text-muted mb-0">{m.booking_status === "confirmed" || m.booking_status === "completed" ? "You are booked for this event." : "This opportunity is no longer open for responses."}</p>
                )}
              </Panel>
              <Panel icon="bi-telephone" title="Partner Contact">
                <ContactCard name={r.contact_name} mobile={r.contact_mobile} email={r.contact_email} />
                <p className="small text-muted mt-2 mb-0">The partner confirms bookings by phone or email. {SITE_NAME} does not take any fee.</p>
              </Panel>
            </div>
          </div>
        </>
      )}
    </div>
  );
}

// ======================================================= admin / ZCC

type AdminList = {
  items: Requirement[]; meta: Meta; counts: Record<"open" | "booked" | "closed" | "cancelled", number>;
  totals: { requirements: number; artists_matched: number; interested: number; booked: number };
  options: { states: IdName[]; art_forms: IdName[] }; can_edit: boolean;
};
type OppFilters = { search: string; state_id: string; art_form_id: string; date_from: string; date_to: string };
const NO_FILTERS: OppFilters = { search: "", state_id: "", art_form_id: "", date_from: "", date_to: "" };

function AdminTabs({ active }: { active: "requirements" | "bookings" }) {
  const { href } = useConsole();
  return (
    <nav className="ar-tabs" aria-label="Booking Management">
      <Link href={href("/bookings")} className={active === "requirements" ? "active" : ""}><i className="bi bi-megaphone" /> Opportunities</Link>
      <Link href={href("/bookings/confirmed")} className={active === "bookings" ? "active" : ""}><i className="bi bi-calendar2-check" /> Bookings</Link>
    </nav>
  );
}

/** Shared by Booking Management and the artist's Find Opportunities. */
function OpportunityFilterBar({ options, onApply, placeholder = "Title, reference or partner" }: { options?: { states: IdName[]; art_forms: IdName[] }; onApply: (f: OppFilters) => void; placeholder?: string }) {
  const [f, setF] = useState<OppFilters>(NO_FILTERS);
  return (
    <div className="bg-light border rounded-3 shadow-sm p-3 mb-3">
      <form className="row align-items-end g-3" onSubmit={(e) => { e.preventDefault(); onApply(f); }}>
        <div className="col-lg-3 col-md-6">
          <label className="form-label fw-bold" htmlFor="bk-search">Search</label>
          <input id="bk-search" type="search" className="form-control" maxLength={100} placeholder={placeholder} value={f.search} onChange={(e) => setF({ ...f, search: e.target.value })} />
        </div>
        <div className="col-lg-2 col-md-6">
          <label className="form-label fw-bold" htmlFor="bk-state">State / UT</label>
          <select id="bk-state" className="form-select" value={f.state_id} onChange={(e) => setF({ ...f, state_id: e.target.value })}>
            <option value="">All</option>
            {options?.states.map((s) => <option key={s.id} value={s.id}>{s.name}</option>)}
          </select>
        </div>
        <div className="col-lg-2 col-md-6">
          <label className="form-label fw-bold" htmlFor="bk-art">Art Form</label>
          <SearchSelect name="bk-art" className="form-select" ariaLabel="Art Form" placeholder="All" value={f.art_form_id}
            onChange={(v) => setF({ ...f, art_form_id: v })} options={toOptions(options?.art_forms)} />
        </div>
        <div className="col-lg-2 col-md-6">
          <label className="form-label fw-bold" htmlFor="bk-from">Event From</label>
          <input id="bk-from" type="date" className="form-control" value={f.date_from} onChange={(e) => setF({ ...f, date_from: e.target.value })} />
        </div>
        <div className="col-lg-2 col-md-6">
          <label className="form-label fw-bold" htmlFor="bk-to">Event To</label>
          <input id="bk-to" type="date" className="form-control" min={f.date_from || undefined} value={f.date_to} onChange={(e) => setF({ ...f, date_to: e.target.value })} />
        </div>
        <div className="col-lg-1 col-md-6 d-flex gap-2">
          <button type="submit" className="theme-btn rounded-2 d-inline-flex align-items-center py-2 px-3">Go</button>
          <button type="button" className="border-btn rounded-2 py-2 px-2" title="Reset" aria-label="Reset filters" onClick={() => { setF(NO_FILTERS); onApply(NO_FILTERS); }}><i className="bi bi-arrow-counterclockwise" /></button>
        </div>
      </form>
    </div>
  );
}

/** /admin/bookings */
export function BookingRequirements() {
  const { href } = useConsole();
  const [status, setStatus] = useState("");
  const [filters, setFilters] = useState<OppFilters>(NO_FILTERS);
  const [page, setPage] = useState(1);
  const qs = new URLSearchParams(Object.entries({ ...filters, status, page: String(page) }).filter(([, v]) => v));
  const { data, error, loading } = useApiData<AdminList>(`/bookings?${qs}`);
  const counts = data ? { "": data.totals.requirements, ...data.counts } : undefined;

  return (
    <div className="container-fluid">
      <PageHeader title="Booking Management" />
      <AdminTabs active="requirements" />
      {data && (
        <div className="ar-kpis">
          <Kpi icon="bi-megaphone" label="Opportunities Posted" value={data.totals.requirements} />
          <Kpi icon="bi-people" label="Artists Reached" value={data.totals.artists_matched} />
          <Kpi icon="bi-hand-thumbs-up" label="Accepted / Interested" value={data.totals.interested} tone="ok" />
          <Kpi icon="bi-calendar2-check" label="Bookings" value={data.totals.booked} tone="warn" />
        </div>
      )}
      <OpportunityFilterBar options={data?.options} onApply={(f) => { setFilters(f); setPage(1); }} />
      <div className="mb-3">
        <StatusTabs tabs={[["", "All"], ["open", "Open"], ["booked", "Booked"], ["closed", "Closed"], ["cancelled", "Cancelled"]]} active={status} counts={counts} onChange={(k) => { setStatus(k); setPage(1); }} />
      </div>
      <ErrorBox message={error} />
      {loading && !data ? <Loader /> : (
        <>
          <div className="table-responsive">
            <table className="table table-bordered table-data align-middle">
              <thead>
                <tr>
                  <th className="bk-col-sno">S.No.</th>
                  <th>Opportunity</th>
                  <th>Posted by</th>
                  <th>Event Date</th>
                  <th>Art Form</th>
                  <th>Artists / Accepted / Booked</th>
                  <th>Status</th>
                  <th className="bk-col-view">View</th>
                </tr>
              </thead>
              <tbody>
                {!data?.items.length ? (
                  <tr><td colSpan={8} className="text-center py-4">No opportunities found.</td></tr>
                ) : data.items.map((r, i) => (
                  <tr key={r.id}>
                    <td>{(data.meta.from ?? 1) + i}</td>
                    <td><b>{r.title}</b><small className="d-block text-muted">{r.reference} · {place(r)}</small></td>
                    <td className="small">{r.organisation}{r.organisation_type && <span className="d-block text-muted">{r.organisation_type}</span>}</td>
                    <td className="small">{dateRange(r)}</td>
                    <td className="small">{[r.art_form, r.sub_art_form].filter(Boolean).join(" – ")}</td>
                    <td><span className="bk-stats">{r.stats?.matched ?? 0} / <b className="text-success">{r.stats?.interested ?? 0}</b> / <b>{r.stats?.booked ?? 0}</b></span></td>
                    <td><ReqBadge r={r} /></td>
                    <td><Link href={`${href("/bookings/view")}?id=${r.id}`} className="btn btn-sm btn-outline-info" title="View" aria-label="View opportunity"><i className="bi bi-eye" /></Link></td>
                  </tr>
                ))}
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

type ConfirmedRow = {
  match_id: number; requirement_id: number; reference: string; title: string; event_date: string; organisation: string;
  artist: ArtistInfo | null; booking_status: BookingStatus; confirmed_via: string | null; confirmed_on: string | null;
  agreed_fee: string | null; remarks: string | null; booked_at: string | null;
};

/** /admin/bookings/confirmed */
export function BookingConfirmedList() {
  const { href } = useConsole();
  const [status, setStatus] = useState("");
  const [filters, setFilters] = useState<OppFilters>(NO_FILTERS);
  const [page, setPage] = useState(1);
  const qs = new URLSearchParams(Object.entries({ ...filters, booking_status: status, page: String(page) }).filter(([, v]) => v));
  const { data, error, loading } = useApiData<{ items: ConfirmedRow[]; meta: Meta; options: { states: IdName[]; art_forms: IdName[] } }>(`/bookings/confirmed?${qs}`);

  return (
    <div className="container-fluid">
      <PageHeader title="Booking Management" />
      <AdminTabs active="bookings" />
      <OpportunityFilterBar options={data?.options} onApply={(f) => { setFilters(f); setPage(1); }} />
      <div className="mb-3">
        <StatusTabs tabs={[["", "All"], ["confirmed", "Confirmed"], ["completed", "Completed"], ["not_performed", "Not Performed"], ["cancelled", "Cancelled"]]} active={status} onChange={(k) => { setStatus(k); setPage(1); }} />
      </div>
      <ErrorBox message={error} />
      {loading && !data ? <Loader /> : (
        <>
          <div className="table-responsive">
            <table className="table table-bordered table-data align-middle">
              <thead>
                <tr>
                  <th className="bk-col-sno">S.No.</th>
                  <th>Artist</th>
                  <th>Opportunity / Partner</th>
                  <th>Event Date</th>
                  <th>Confirmed</th>
                  <th>Agreed (note)</th>
                  <th>Status</th>
                  <th className="bk-col-view">View</th>
                </tr>
              </thead>
              <tbody>
                {!data?.items.length ? (
                  <tr><td colSpan={8} className="text-center py-4">No bookings found.</td></tr>
                ) : data.items.map((b, i) => (
                  <tr key={b.match_id}>
                    <td>{(data.meta.from ?? 1) + i}</td>
                    <td><b>{b.artist?.name ?? "—"}</b><small className="d-block text-muted">{b.artist?.type} {b.artist?.mobile ? `· ${b.artist.mobile}` : ""}</small></td>
                    <td><span className="d-block">{b.title}</span><small className="text-muted">{b.reference} · {b.organisation}</small></td>
                    <td className="small">{formatDate(b.event_date)}</td>
                    <td className="small">{b.confirmed_via === "email" ? "Email" : b.confirmed_via === "call" ? "Phone call" : "—"}<br />{formatDate(b.confirmed_on)}</td>
                    <td className="small">{dash(b.agreed_fee)}</td>
                    <td><span className={`badge ${BOOKING_BADGE[b.booking_status]}`}>{b.booking_status === "confirmed" ? "Confirmed" : b.booking_status === "completed" ? "Completed" : b.booking_status === "not_performed" ? "Not Performed" : "Cancelled"}</span></td>
                    <td><Link href={`${href("/bookings/view")}?id=${b.requirement_id}`} className="btn btn-sm btn-outline-info" title="View" aria-label="View opportunity"><i className="bi bi-eye" /></Link></td>
                  </tr>
                ))}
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

/** /admin/bookings/view?id= */
export function BookingAdminView() {
  const id = useSearchParams().get("id");
  const { href, can } = useConsole();
  const { data, error, loading, reload } = useApiData<{
    requirement: Requirement; matches: MatchRow[]; media: Media[]; can_edit: boolean;
    organisation: { id: number; is_partner: boolean; name: string; regno: string | null; category: string | null; contact_person: string; email: string | null; mobile: string | null } | null;
  }>(id ? `/bookings/${encodeURIComponent(id)}` : null);

  async function status(action: "close" | "cancel" | "reopen") {
    if (!data) return;
    let reason: string | null = null;
    if (action !== "reopen") {
      reason = await promptText(action === "cancel" ? "Cancel this opportunity?" : "Close this opportunity?", "Reason (recorded on the opportunity)", true);
      if (reason === null) return;
    } else if (!(await confirmAction("Reopen this opportunity?", "Artists will be able to respond again.", "Yes, reopen"))) return;
    try {
      const res = await http.post(`/bookings/${data.requirement.id}/status`, { action, reason });
      await success(res.message, ...STATUS_RESULT[action]);
      reload();
    } catch (e) {
      await failure(e);
    }
  }

  const back = href("/bookings");
  if (!id) return <div className="container-fluid"><PageHeader title="Opportunity" backHref={back} /><ErrorBox message="No opportunity selected." /></div>;
  const r = data?.requirement;
  return (
    <div className="container-fluid">
      <PageHeader title="Opportunity Details" backHref={back} />
      <ErrorBox message={error} />
      {loading && !data ? <Loader /> : r && data && (
        <>
          <section className="oh-card ar-hero compact">
            <div className="flex-grow-1 min-w-0">
              <div className="d-flex flex-wrap align-items-center gap-2">
                <h2 className="ar-hero-name">{r.title}</h2>
                <ReqBadge r={r} />
                {r.visibility === "invite_only" && <span className="badge bg-info text-dark">Invite only</span>}
              </div>
              <div className="ar-hero-meta">
                <span><i className="bi bi-hash" /> {r.reference}</span>
                <span><i className="bi bi-calendar-event" /> {dateRange(r)}</span>
                <span><i className="bi bi-geo-alt" /> {place(r)}</span>
                <span><i className="bi bi-send" /> Published {formatDate(r.published_at, true)}</span>
              </div>
              {r.close_reason && <div className="small mt-1 text-muted">Note: {r.close_reason}</div>}
            </div>
            {data.can_edit && (
              <div className="d-flex flex-wrap gap-2">
                {r.live && <button type="button" className="btn btn-outline-secondary rounded-2" onClick={() => status("close")}><i className="bi bi-lock me-1" />Close</button>}
                {r.status === "closed" && <button type="button" className="btn btn-outline-success rounded-2" onClick={() => status("reopen")}><i className="bi bi-unlock me-1" />Reopen</button>}
                {(r.live || r.status === "closed") && <button type="button" className="btn btn-outline-danger rounded-2" onClick={() => status("cancel")}><i className="bi bi-x-circle me-1" />Cancel</button>}
              </div>
            )}
          </section>
          {r.stats && (
            <div className="ar-kpis">
              <Kpi icon="bi-people" label="Artists Reached" value={r.stats.matched} />
              <Kpi icon="bi-send-check" label="Requests Sent" value={r.stats.invited} />
              <Kpi icon="bi-hand-thumbs-up" label="Accepted / Interested" value={r.stats.interested} tone="ok" />
              <Kpi icon="bi-calendar2-check" label="Booked" value={r.stats.booked} tone="warn" />
            </div>
          )}
          <Panel icon="bi-people" title="Artists & Responses">
            <MatchTable rows={data.matches} mode="admin" live={r.live} />
          </Panel>
          {data.media.length > 0 && <Panel icon="bi-images" title="Event Photos & Videos"><MediaGallery items={data.media} /></Panel>}
          <div className="row g-3">
            <div className="col-lg-8"><RequirementDetails r={r} showContact={false} /></div>
            <div className="col-lg-4">
              {data.organisation && (
                <Panel icon="bi-building" title={data.organisation.is_partner ? "Engagement Partner" : "Posted by"}
                  action={data.organisation.is_partner && can("/engagement-partners") ? <Link href={`${href("/engagement-partners/view")}?id=${data.organisation.id}`} className="oh-viewall">Profile <i className="bi bi-arrow-right" /></Link> : undefined}>
                  <dl className="ar-dl single">
                    <div><dt>Name</dt><dd>{data.organisation.name}</dd></div>
                    <div><dt>Registration No.</dt><dd>{dash(data.organisation.regno)}</dd></div>
                    <div><dt>Type</dt><dd>{dash(data.organisation.category)}</dd></div>
                    <div><dt>Contact Person</dt><dd>{data.organisation.contact_person}</dd></div>
                  </dl>
                  <div className="mt-2"><ContactCard name="Account contact" mobile={data.organisation.mobile} email={data.organisation.email} /></div>
                </Panel>
              )}
              <Panel icon="bi-telephone" title="Event Contact Person">
                <ContactCard name={r.contact_name} mobile={r.contact_mobile} email={r.contact_email} />
              </Panel>
            </div>
          </div>
        </>
      )}
    </div>
  );
}
