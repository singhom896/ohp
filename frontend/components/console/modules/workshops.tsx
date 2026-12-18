"use client";

// Workshops for artists.
//   WorkshopsList / Create / Edit   /admin/workshops: a ZCC adds workshops (venue, start / end
//                                   date and time, art forms) in the own States / UTs.
//   ArtistWorkshops                 /artist/upcoming-workshops: artists browse upcoming workshops.
// Backend: Console\WorkshopController.
import { useState } from "react";
import { makeCrud } from "../crud/makeCrud";
import { dash, statusField } from "../crud/common";
import { useApiData } from "../crud/useApi";
import PageBand from "../ui/PageBand";
import Chips from "../ui/Chips";
import { ErrorBox, Loader } from "../ui/PageHeader";
import { SelectInput, toOptions, type Option } from "../ui/fields";
import { CONSOLE_BASE } from "@/lib/console-base";

type Row = { id: number; status: number } & Record<string, unknown>;

type Workshop = {
  id: number;
  title: string;
  description: string | null;
  art_forms: string[];
  state_name: string | null;
  district_name: string | null;
  venue: string;
  map_url: string | null;
  when: string;
  state: "upcoming" | "ongoing" | "completed";
  seats: number | null;
  contact_person: string | null;
  contact_mobile: string | null;
  contact_email: string | null;
  attachment_url: string | null;
  added_by: string;
  in_own_state?: boolean;
};

const STATE_BADGE = { upcoming: "bg-primary", ongoing: "bg-success", completed: "bg-secondary" } as const;
const where = (r: Record<string, unknown>) => [r.district_name, r.state_name].filter(Boolean).join(", ");

// ---- Console: manage workshops ----------------------------------------------
export const { List: WorkshopsList, Create: WorkshopsCreate, Edit: WorkshopsEdit } = makeCrud<Row>(
  {
    endpoint: "/workshops",
    module: "/workshops",
    title: "Workshops",
    entity: "Workshop",
    createHref: `${CONSOLE_BASE}/workshops/create`,
    editHref: (r) => `${CONSOLE_BASE}/workshops/edit?id=${r.id}`,
    deletable: true,
    statusLabel: "Visible to Artists",
    columns: [
      {
        key: "title",
        header: "Workshop",
        render: (r) => (
          <span className="oh-wrap">
            <b>{String(r.title)}</b>
            <small className="d-block text-muted">{(r.art_forms as string[]).join(", ")}</small>
          </span>
        ),
      },
      {
        key: "starts_at",
        header: "When",
        render: (r) => (
          <span className="oh-wrap">
            {String(r.when)}{" "}
            <span className={`badge ${STATE_BADGE[r.state as Workshop["state"]]}`}>{String(r.state)}</span>
          </span>
        ),
      },
      { key: "state_name", header: "Location", render: (r) => <span className="oh-wrap">{String(r.venue)}<small className="d-block text-muted">{dash(where(r))}</small></span> },
      { key: "seats", header: "Seats", render: (r) => dash(r.seats) },
      { key: "added_by", header: "Added By", render: (r) => <small className="oh-wrap">{dash(r.added_by)}</small> },
    ],
  },
  {
    endpoint: "/workshops",
    listHref: `${CONSOLE_BASE}/workshops`,
    entity: "Workshop",
    multipart: true,
    defaults: {
      title: "", description: "", art_form_ids: [], state_id: "", district_id: "", venue: "", map_url: "",
      starts_at: "", ends_at: "", seats: "",
      contact_person: "", contact_mobile: "", contact_email: "", status: "1",
    },
    fromItem: (i) => {
      const v: Record<string, unknown> = { ...i, status: String(i.status), state_id: String(i.state_id ?? ""), district_id: i.district_id ? String(i.district_id) : "" };
      for (const k of ["description", "map_url", "seats", "contact_person", "contact_mobile", "contact_email"]) v[k] = i[k] ?? "";
      return v;
    },
    fields: [
      { name: "title", label: "Workshop Title", type: "text", icon: "bi-easel", required: true, maxLength: 255, col: "col-lg-9" },
      { ...statusField(), col: "col-lg-3" },
      {
        name: "art_form_ids", label: "Art Forms", type: "checkboxes", required: true, col: "col-lg-12",
        optionsFrom: { url: () => "/workshops/options", pick: (d) => toOptions((d as { art_forms: unknown }).art_forms).sort((a, b) => a.label.localeCompare(b.label, "en", { sensitivity: "base" })) },
        help: "The art forms the workshop covers.",
      },
      { name: "starts_at", label: "Start Date and Time", type: "datetime-local", icon: "bi-calendar-event", required: true, max: "9999-12-31T23:59", col: "col-lg-6", help: "When the workshop begins." },
      { name: "ends_at", label: "End Date and Time", type: "datetime-local", icon: "bi-calendar-check", required: true, max: "9999-12-31T23:59", col: "col-lg-6", help: "For multi-day workshops, pick the last day and time." },
      {
        name: "state_id", label: "State / UT", type: "select", icon: "bi-map", required: true, col: "col-lg-3", emptyOption: "Select State / UT", resets: ["district_id"],
        optionsFrom: { url: () => "/workshops/options", pick: (d) => toOptions((d as { states: unknown }).states) },
        help: "A ZCC can add workshops only in its own member States / UTs.",
      },
      {
        name: "district_id", label: "District", type: "select", icon: "bi-geo", col: "col-lg-3", emptyOption: "Select District",
        optionsFrom: {
          url: (v) => (v.state_id ? `/workshops/districts?state_id=${v.state_id}` : null),
          pick: (d) => toOptions((d as { districts: unknown }).districts),
        },
      },
      { name: "seats", label: "Seats", type: "number", icon: "bi-people", min: 1, col: "col-lg-3", help: "Optional. Number of participants." },
      { name: "map_url", label: "Google Maps Link", type: "url", icon: "bi-geo-alt", maxLength: 2048, placeholder: "https://", col: "col-lg-3" },
      { name: "venue", label: "Venue / Location", type: "textarea", rows: 2, required: true, maxLength: 500, col: "col-lg-6", help: "Name and full address of the venue." },
      { name: "description", label: "About the Workshop", type: "textarea", rows: 2, maxLength: 5000, col: "col-lg-6", help: "Who can join, resource persons, how to register." },
      { name: "contact_person", label: "Contact Person", type: "text", icon: "bi-person", maxLength: 150, col: "col-lg-3" },
      { name: "contact_mobile", label: "Mobile", type: "text", icon: "bi-telephone", maxLength: 10, pattern: "[6-9][0-9]{9}", patternMessage: "Enter a valid 10-digit mobile number.", col: "col-lg-3" },
      { name: "contact_email", label: "Email", type: "email", icon: "bi-envelope", maxLength: 191, col: "col-lg-3" },
      { name: "attachment", label: "Brochure / Poster", type: "file", maxSizeMb: 5, icon: "bi-paperclip", accept: ".pdf,.jpg,.jpeg,.png", currentUrlKey: "attachment_url", col: "col-lg-3", help: "Optional. PDF, JPG or PNG, max 5MB." },
    ],
  }
);

// ---- Artist: browse workshops ---------------------------------------------------
type ArtistData = { items: Workshop[]; states: { id: number; name: string; total: number }[]; art_forms: Option[]; own_state: number | null };

export function ArtistWorkshops() {
  const [state, setState] = useState("");
  const [artForm, setArtForm] = useState("");
  const [past, setPast] = useState(false);

  const params = new URLSearchParams();
  if (state) params.set("state_id", state);
  if (artForm) params.set("art_form_id", artForm);
  if (past) params.set("past", "1");
  const { data, error, loading } = useApiData<ArtistData>(`/artist/workshops?${params}`);

  return (
    <div className="container-fluid ar-page ar-page-full pt-page">
      <PageBand title="Workshops" icon="bi-easel" subtitle="Workshops organised by the Zonal Cultural Centres. Workshops in your State / UT are shown first." />

      <div className="pt-filter"><div className="row g-3 align-items-end">
        <div className="col-md-4">
          <SelectInput name="ws-state" label="State / UT" icon="bi-map" value={state} placeholder="All States / UTs"
            options={(data?.states ?? []).map((s) => ({ value: String(s.id), label: `${s.name} (${s.total})` }))} onChange={setState} />
        </div>
        <div className="col-md-4">
          <SelectInput searchable name="ws-art" label="Art Form" icon="bi-palette" value={artForm} placeholder="All Art Forms"
            options={data?.art_forms ?? []} onChange={setArtForm} />
        </div>
        <div className="col-md-4">
          <div className="form-check form-switch mb-2">
            <input className="form-check-input" type="checkbox" role="switch" id="ws-past" checked={past} onChange={(e) => setPast(e.target.checked)} />
            <label className="form-check-label" htmlFor="ws-past">Show past workshops</label>
          </div>
        </div>
      </div></div>

      <ErrorBox message={error} />
      {loading && !data ? (
        <Loader />
      ) : !data?.items.length ? (
        <div className="ar-empty">
          <i className="bi bi-easel" aria-hidden="true" />
          <p>{past ? "No past workshops." : "No upcoming workshops right now. Please check again later."}</p>
        </div>
      ) : (
        <div className="row g-3">
          {data.items.map((w) => (
            <div className="col-md-6 col-xl-4" key={w.id}>
              <article className="oh-card pt-card h-100 p-3 d-flex flex-column gap-2">
                <div className="d-flex flex-wrap gap-1">
                  <span className={`badge ${STATE_BADGE[w.state]} text-capitalize`}>{w.state}</span>
                  {w.in_own_state && <span className="badge bg-warning text-dark">In your State</span>}
                </div>
                <h3 className="h6 fw-bold mb-0">{w.title}</h3>
                <p className="small mb-0"><i className="bi bi-calendar-event me-1" aria-hidden="true" />{w.when}</p>
                <p className="small mb-0">
                  <i className="bi bi-geo-alt me-1" aria-hidden="true" />{w.venue}
                  {where(w as unknown as Record<string, unknown>) ? <span className="text-muted"> ({where(w as unknown as Record<string, unknown>)})</span> : null}
                </p>
                <div><Chips names={w.art_forms} max={4} /></div>
                {w.seats ? <p className="small mb-0"><i className="bi bi-people me-1" aria-hidden="true" />{w.seats} seats</p> : null}
                {w.description && <p className="small mb-0 text-muted" style={{ whiteSpace: "pre-line" }}>{w.description}</p>}
                <div className="small mt-auto pt-card-foot">
                  {w.contact_person && <div><i className="bi bi-person me-1" aria-hidden="true" />{w.contact_person}</div>}
                  {w.contact_mobile && <div><i className="bi bi-telephone me-1" aria-hidden="true" /><a href={`tel:${w.contact_mobile}`}>{w.contact_mobile}</a></div>}
                  {w.contact_email && <div><i className="bi bi-envelope me-1" aria-hidden="true" /><a href={`mailto:${w.contact_email}`}>{w.contact_email}</a></div>}
                  {w.map_url && <div><i className="bi bi-map me-1" aria-hidden="true" /><a href={w.map_url} target="_blank" rel="noopener noreferrer">View on map</a></div>}
                  {w.attachment_url && <div><i className="bi bi-paperclip me-1" aria-hidden="true" /><a href={w.attachment_url} target="_blank" rel="noopener noreferrer">Brochure / Poster</a></div>}
                  <div className="text-muted mt-1">By {w.added_by}</div>
                </div>
              </article>
            </div>
          ))}
        </div>
      )}
    </div>
  );
}
