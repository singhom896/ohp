"use client";

// Art / Performance Centres.
//   ArtCentresList / Create / Edit   /admin/art-centres: a ZCC official adds the centres in the
//                                    States / UTs of the own ZCC; Ministry / Admin manage all.
//   PerformanceCentres               /artist/performance-centres: artists browse the active centres.
// Backend: Console\ArtCentreController.
/* eslint-disable @next/next/no-img-element -- photos come from the Laravel host */
import { useState } from "react";
import { makeCrud } from "../crud/makeCrud";
import { dash, statusField } from "../crud/common";
import { useApiData } from "../crud/useApi";
import PageBand from "../ui/PageBand";
import { ErrorBox, Loader } from "../ui/PageHeader";
import { SelectInput, TextInput, toOptions } from "../ui/fields";
import { CONSOLE_BASE } from "@/lib/console-base";

type Row = { id: number; status: number } & Record<string, unknown>;

type Centre = {
  id: number;
  name: string;
  centre_type: string;
  state_name: string | null;
  district_name: string | null;
  city: string | null;
  address: string;
  pincode: string | null;
  capacity: number | null;
  facilities: string | null;
  description: string | null;
  contact_person: string | null;
  contact_mobile: string | null;
  contact_email: string | null;
  map_url: string | null;
  photo_url: string | null;
  added_by: string;
};

const place = (r: Record<string, unknown>) => [r.city, r.district_name, r.state_name].filter(Boolean).join(", ");

// ---- Console: manage centres -----------------------------------------------
export const { List: ArtCentresList, Create: ArtCentresCreate, Edit: ArtCentresEdit } = makeCrud<Row>(
  {
    endpoint: "/art-centres",
    module: "/art-centres",
    title: "Performance Centres",
    entity: "Centre",
    createHref: `${CONSOLE_BASE}/art-centres/create`,
    editHref: (r) => `${CONSOLE_BASE}/art-centres/edit?id=${r.id}`,
    deletable: true,
    statusLabel: "Visible to Artists",
    columns: [
      {
        key: "photo_url",
        header: "Photo",
        sortable: false,
        render: (r) =>
          r.photo_url ? (
            <a href={String(r.photo_url)} target="_blank" rel="noopener noreferrer">
              <img src={String(r.photo_url)} alt={String(r.name)} className="thumb-preview" />
            </a>
          ) : (
            "—"
          ),
      },
      { key: "name", header: "Centre", render: (r) => <span className="oh-wrap"><b>{String(r.name)}</b><small className="d-block text-muted">{String(r.centre_type)}</small></span> },
      { key: "state_name", header: "Location", render: (r) => <span className="oh-wrap">{dash(place(r))}</span> },
      { key: "capacity", header: "Capacity", render: (r) => dash(r.capacity) },
      { key: "contact_person", header: "Contact", render: (r) => <>{dash(r.contact_person)}{r.contact_mobile ? <small className="d-block text-muted">{String(r.contact_mobile)}</small> : null}</> },
      { key: "added_by", header: "Added By", render: (r) => <small className="oh-wrap">{dash(r.added_by)}</small> },
    ],
  },
  {
    endpoint: "/art-centres",
    listHref: `${CONSOLE_BASE}/art-centres`,
    entity: "Centre",
    multipart: true,
    defaults: {
      name: "", centre_type: "", state_id: "", district_id: "", city: "", address: "", pincode: "", capacity: "",
      facilities: "", description: "", contact_person: "", contact_mobile: "", contact_email: "", map_url: "", status: "1",
    },
    fromItem: (i) => {
      const v: Record<string, unknown> = { ...i, status: String(i.status), state_id: String(i.state_id ?? ""), district_id: i.district_id ? String(i.district_id) : "" };
      for (const k of ["city", "pincode", "capacity", "facilities", "description", "contact_person", "contact_mobile", "contact_email", "map_url"]) v[k] = i[k] ?? "";
      return v;
    },
    fields: [
      { name: "name", label: "Name of the Centre", type: "text", icon: "bi-building", required: true, maxLength: 200, col: "col-lg-6" },
      {
        name: "centre_type", label: "Type of Centre", type: "select", icon: "bi-tags", required: true, col: "col-lg-3", emptyOption: "Select Type",
        optionsFrom: { url: () => "/art-centres/options", pick: (d) => toOptions((d as { types: unknown }).types) },
      },
      { ...statusField(), col: "col-lg-3" },
      {
        name: "state_id", label: "State / UT", type: "select", icon: "bi-map", required: true, col: "col-lg-3", emptyOption: "Select State / UT", resets: ["district_id"],
        optionsFrom: { url: () => "/art-centres/options", pick: (d) => toOptions((d as { states: unknown }).states) },
        help: "A ZCC can add centres only in its own member States / UTs.",
      },
      {
        name: "district_id", label: "District", type: "select", icon: "bi-geo", col: "col-lg-3", emptyOption: "Select District",
        optionsFrom: {
          url: (v) => (v.state_id ? `/art-centres/districts?state_id=${v.state_id}` : null),
          pick: (d) => toOptions((d as { districts: unknown }).districts),
        },
      },
      { name: "city", label: "City / Town", type: "text", icon: "bi-signpost", maxLength: 100, col: "col-lg-3" },
      { name: "pincode", label: "PIN Code", type: "text", icon: "bi-mailbox", maxLength: 6, pattern: "[0-9]{6}", patternMessage: "Enter a 6-digit PIN code.", col: "col-lg-3" },
      { name: "address", label: "Address", type: "textarea", rows: 2, required: true, maxLength: 500, col: "col-lg-8" },
      { name: "capacity", label: "Seating / Audience Capacity", type: "number", icon: "bi-people", min: 1, col: "col-lg-4" },
      { name: "facilities", label: "Facilities", type: "textarea", rows: 3, maxLength: 2000, col: "col-lg-6", help: "E.g. stage size, sound & lights, green rooms, parking, accessibility." },
      { name: "description", label: "About the Centre", type: "textarea", rows: 3, maxLength: 5000, col: "col-lg-6", help: "How artists can use or book it, timings, charges." },
      { name: "contact_person", label: "Contact Person", type: "text", icon: "bi-person", maxLength: 150, col: "col-lg-3" },
      { name: "contact_mobile", label: "Mobile", type: "text", icon: "bi-telephone", maxLength: 10, pattern: "[6-9][0-9]{9}", patternMessage: "Enter a valid 10-digit mobile number.", col: "col-lg-3" },
      { name: "contact_email", label: "Email", type: "email", icon: "bi-envelope", maxLength: 191, col: "col-lg-3" },
      { name: "map_url", label: "Google Maps Link", type: "url", icon: "bi-geo-alt", maxLength: 2048, placeholder: "https://", col: "col-lg-3" },
      {
        name: "photo", label: "Photo", type: "file", maxSizeMb: 5, icon: "bi-image", preview: true, accept: ".jpg,.jpeg,.png,.webp",
        currentUrlKey: "photo_url", col: "col-lg-6", help: "Optional. JPG, PNG or WEBP, max 5MB.",
      },
    ],
  }
);

// ---- Artist: browse centres ---------------------------------------------------
type ArtistData = {
  items: Centre[];
  states: { id: number; name: string; total: number }[];
  districts: { id: number; name: string }[];
  types: string[];
  filters: { state_id: number | null; district_id: number | null; type: string | null; q: string };
  own_state: number | null;
};

export function PerformanceCentres() {
  // null = not chosen yet: the API starts with the artist's own State.
  const [state, setState] = useState<string | null>(null);
  const [district, setDistrict] = useState("");
  const [type, setType] = useState("");
  const [q, setQ] = useState("");
  const [search, setSearch] = useState("");

  const params = new URLSearchParams();
  if (state !== null) params.set("state_id", state);
  if (district) params.set("district_id", district);
  if (type) params.set("type", type);
  if (search) params.set("q", search);
  const { data, error, loading } = useApiData<ArtistData>(`/artist/art-centres?${params}`);

  const stateValue = state ?? (data?.filters.state_id ? String(data.filters.state_id) : "");

  return (
    <div className="container-fluid ar-page ar-page-full pt-page">
      <PageBand title="Performance Centres" icon="bi-building" subtitle="Auditoriums, open-air theatres, rehearsal spaces and galleries listed by the Zonal Cultural Centres, where you can perform or practise." />

      <div className="pt-filter"><form
        className="row g-3 align-items-end"
        onSubmit={(e) => {
          e.preventDefault();
          setSearch(q.trim());
        }}
      >
        <div className="col-md-3">
          <SelectInput
            name="pc-state" label="State / UT" icon="bi-map" value={stateValue} placeholder="All States / UTs"
            options={(data?.states ?? []).map((s) => ({ value: String(s.id), label: `${s.name} (${s.total})` }))}
            onChange={(v) => { setState(v); setDistrict(""); }}
          />
        </div>
        <div className="col-md-3">
          <SelectInput
            name="pc-district" label="District" icon="bi-geo" value={district} placeholder="All Districts" disabled={!stateValue}
            options={(data?.districts ?? []).map((d) => ({ value: String(d.id), label: d.name }))}
            onChange={setDistrict}
          />
        </div>
        <div className="col-md-3">
          <SelectInput
            name="pc-type" label="Type" icon="bi-tags" value={type} placeholder="All Types"
            options={(data?.types ?? []).map((t) => ({ value: t, label: t }))}
            onChange={setType}
          />
        </div>
        <div className="col-md-3">
          <TextInput name="pc-q" label="Search" icon="bi-search" value={q} onChange={setQ} placeholder="Name, city or address" />
        </div>
      </form></div>

      <ErrorBox message={error} />
      {loading && !data ? (
        <Loader />
      ) : !data?.items.length ? (
        <div className="ar-empty">
          <i className="bi bi-building" aria-hidden="true" />
          <p>No centres found{stateValue ? " in this State / UT" : ""}.</p>
          {stateValue && (
            <button type="button" className="border-btn rounded-2 py-2 px-3" onClick={() => { setState(""); setDistrict(""); }}>
              Show all States / UTs
            </button>
          )}
        </div>
      ) : (
        <div className="row g-3">
          {data.items.map((c) => (
            <div className="col-md-6 col-xl-4" key={c.id}>
              <article className="oh-card pt-card h-100 overflow-hidden d-flex flex-column">
                {c.photo_url && <img src={c.photo_url} alt={c.name} style={{ width: "100%", height: 180, objectFit: "cover" }} />}
                <div className="p-3 d-flex flex-column gap-2 flex-grow-1">
                  <div>
                    <span className="badge bg-light text-dark border mb-1">{c.centre_type}</span>
                    <h3 className="h6 fw-bold mb-0">{c.name}</h3>
                    <small className="text-muted">{place(c as unknown as Record<string, unknown>)}</small>
                  </div>
                  <p className="small mb-0"><i className="bi bi-geo-alt me-1" aria-hidden="true" />{c.address}{c.pincode ? ` – ${c.pincode}` : ""}</p>
                  {c.capacity ? <p className="small mb-0"><i className="bi bi-people me-1" aria-hidden="true" />Capacity: {c.capacity.toLocaleString("en-IN")}</p> : null}
                  {c.facilities && <p className="small mb-0" style={{ whiteSpace: "pre-line" }}><b>Facilities:</b> {c.facilities}</p>}
                  {c.description && <p className="small mb-0 text-muted" style={{ whiteSpace: "pre-line" }}>{c.description}</p>}
                  <div className="small mt-auto pt-card-foot">
                    {c.contact_person && <div><i className="bi bi-person me-1" aria-hidden="true" />{c.contact_person}</div>}
                    {c.contact_mobile && <div><i className="bi bi-telephone me-1" aria-hidden="true" /><a href={`tel:${c.contact_mobile}`}>{c.contact_mobile}</a></div>}
                    {c.contact_email && <div><i className="bi bi-envelope me-1" aria-hidden="true" /><a href={`mailto:${c.contact_email}`}>{c.contact_email}</a></div>}
                    {c.map_url && <div><i className="bi bi-map me-1" aria-hidden="true" /><a href={c.map_url} target="_blank" rel="noopener noreferrer">View on map</a></div>}
                    <div className="text-muted mt-1">Listed by {c.added_by}</div>
                  </div>
                </div>
              </article>
            </div>
          ))}
        </div>
      )}
    </div>
  );
}
