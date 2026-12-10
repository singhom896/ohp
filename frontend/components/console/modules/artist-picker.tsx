"use client";

// Popup to pick preferred artists for an invite-only opportunity (Post
// Opportunity form). Lists approved artists from Search Artists or the
// partner's shortlist; at most `max` can be picked. Backend:
// GET /partner/artists?accreditation=accredited, GET /partner/shortlist.
/* eslint-disable @next/next/no-img-element -- uploads are served by the Laravel host */
import { useState } from "react";
import { useApiData } from "../crud/useApi";
import { Pagination } from "../ui/DataTable";
import { ErrorBox, Loader } from "../ui/PageHeader";
import FormDialog from "../ui/FormDialog";
import { toOptions } from "../ui/fields";
import SearchSelect from "@/components/common/SearchSelect";

export type PickedArtist = { id: number; name: string };

type IdName = { id: number; name: string };
type Card = { id: number; name: string; type: string; location: string; art_forms: string[]; photo: string | null; accredited: boolean };
type SearchData = {
  items: Card[]; meta: { current_page: number; last_page: number; total: number };
  options: { art_forms: IdName[]; states: IdName[]; types: { value: string; label: string }[] };
};
type Filters = { search: string; type: string; art_form: string; state_id: string };

export default function ArtistPickerDialog({ selected, max, artForm = "", onClose, onDone }: {
  selected: PickedArtist[]; max: number; artForm?: string; onClose: () => void; onDone: (artists: PickedArtist[]) => void;
}) {
  const [tab, setTab] = useState<"search" | "shortlist">("search");
  const [picked, setPicked] = useState<PickedArtist[]>(selected);
  const start: Filters = { search: "", type: "", art_form: artForm, state_id: "" };
  const [draft, setDraft] = useState<Filters>(start);
  const [filters, setFilters] = useState<Filters>(start);
  const [page, setPage] = useState(1);
  const qs = new URLSearchParams(Object.entries({ ...filters, accreditation: "accredited", page: String(page) }).filter(([, v]) => v));
  const search = useApiData<SearchData>(tab === "search" ? `/partner/artists?${qs}` : null);
  const shortlist = useApiData<{ items: Card[] }>(tab === "shortlist" ? "/partner/shortlist" : null);
  const o = search.data?.options;
  const full = picked.length >= max;

  const isPicked = (id: number) => picked.some((p) => p.id === id);
  const toggle = (a: Card) => setPicked((cur) => (cur.some((p) => p.id === a.id) ? cur.filter((p) => p.id !== a.id) : cur.length >= max ? cur : [...cur, { id: a.id, name: a.name }]));

  const rows = (items: Card[]) => (
    <ul className="pk-list">
      {items.map((a) => {
        const on = isPicked(a.id);
        const blocked = !a.accredited || (!on && full);
        return (
          <li key={a.id} className={`pk-row${on ? " on" : ""}${blocked && !on ? " off" : ""}`}>
            <label>
              <input type="checkbox" className="form-check-input" checked={on} disabled={blocked && !on} onChange={() => toggle(a)} />
              <span className="bk-avatar">{a.photo ? <img src={a.photo} alt="" /> : <i className="bi bi-person" aria-hidden="true" />}</span>
              <span className="pk-info">
                <b>{a.name}</b>
                <small>{a.type}{a.art_forms.length ? ` · ${a.art_forms.join(", ")}` : ""}</small>
                <small><i className="bi bi-geo-alt" aria-hidden="true" /> {a.location || "—"}</small>
              </span>
              {!a.accredited && <span className="badge bg-light text-muted border ms-auto">Not approved</span>}
            </label>
          </li>
        );
      })}
    </ul>
  );

  return (
    <FormDialog title="Select Artists" icon="bi-person-check" onClose={onClose}>
      <p className="small text-muted mb-2">
        Choose up to <b>{max}</b> approved artists / groups. When you publish, they are sent the engagement request by email and SMS.
      </p>

      <div className="pk-picked" aria-live="polite">
        <span className="fw-bold me-1">Selected {picked.length}/{max}:</span>
        {picked.length ? picked.map((p) => (
          <span key={p.id} className="pk-chip">
            {p.name}
            <button type="button" aria-label={`Remove ${p.name}`} onClick={() => setPicked((cur) => cur.filter((x) => x.id !== p.id))}><i className="bi bi-x" aria-hidden="true" /></button>
          </span>
        )) : <span className="text-muted small">None yet</span>}
      </div>

      <ul className="nav nav-tabs mb-3" role="tablist">
        <li className="nav-item"><button type="button" role="tab" aria-selected={tab === "search"} className={`nav-link${tab === "search" ? " active" : ""}`} onClick={() => setTab("search")}><i className="bi bi-search me-1" />Search Artists</button></li>
        <li className="nav-item"><button type="button" role="tab" aria-selected={tab === "shortlist"} className={`nav-link${tab === "shortlist" ? " active" : ""}`} onClick={() => setTab("shortlist")}><i className="bi bi-star me-1" />Shortlisted Artists</button></li>
      </ul>

      {tab === "search" ? (
        <>
          <form className="row g-2 align-items-end mb-3" onSubmit={(e) => { e.preventDefault(); setFilters(draft); setPage(1); }}>
            <div className="col-md-6">
              <label className="form-label small fw-bold" htmlFor="pk-q">Name / Registration ID</label>
              <input id="pk-q" type="search" className="form-control" maxLength={100} value={draft.search} onChange={(e) => setDraft((c) => ({ ...c, search: e.target.value }))} />
            </div>
            <div className="col-md-6">
              <label className="form-label small fw-bold" htmlFor="pk-type">Category</label>
              <select id="pk-type" className="form-select" value={draft.type} onChange={(e) => setDraft((c) => ({ ...c, type: e.target.value }))}>
                <option value="">All – artists, groups, institutes</option>
                {o?.types.map((t) => <option key={t.value} value={t.value}>{t.label}</option>)}
              </select>
            </div>
            <div className="col-md-5">
              <label className="form-label small fw-bold" htmlFor="pk-art">Art Form</label>
              <SearchSelect name="pk-art" className="form-select" ariaLabel="Art Form" placeholder="All" value={draft.art_form}
                onChange={(v) => setDraft((c) => ({ ...c, art_form: v }))} options={toOptions(o?.art_forms)} />
            </div>
            <div className="col-md-4">
              <label className="form-label small fw-bold" htmlFor="pk-state">State / UT</label>
              <select id="pk-state" className="form-select" value={draft.state_id} onChange={(e) => setDraft((c) => ({ ...c, state_id: e.target.value }))}>
                <option value="">All</option>
                {o?.states.map((s) => <option key={s.id} value={s.id}>{s.name}</option>)}
              </select>
            </div>
            <div className="col-md-3 d-flex gap-2">
              <button type="submit" className="theme-btn rounded-2 d-inline-flex align-items-center justify-content-center py-2 px-3 flex-grow-1"><i className="bi bi-search me-1" />Search</button>
            </div>
          </form>
          <ErrorBox message={search.error} />
          {search.loading && !search.data ? <Loader /> : !search.data?.items.length ? (
            <div className="ar-empty"><i className="bi bi-search" aria-hidden="true" /><p>No approved artists match these filters.</p></div>
          ) : (
            <>
              <p className="small text-muted mb-2">{search.data.meta.total} found</p>
              {rows(search.data.items)}
              <div className="d-flex justify-content-end mt-2">
                <Pagination current={search.data.meta.current_page} pages={search.data.meta.last_page} onPage={setPage} />
              </div>
            </>
          )}
        </>
      ) : (
        <>
          <ErrorBox message={shortlist.error} />
          {shortlist.loading && !shortlist.data ? <Loader /> : !shortlist.data?.items.length ? (
            <div className="ar-empty"><i className="bi bi-star" aria-hidden="true" /><p>No shortlisted artists yet.</p></div>
          ) : rows(shortlist.data.items)}
        </>
      )}

      <div className="pk-foot">
        {full && <small className="text-muted me-auto">Maximum {max} artists selected.</small>}
        <button type="button" className="border-btn rounded-2 py-2 px-3" onClick={onClose}>Cancel</button>
        <button type="button" className="cms-btn rounded-2 py-2 px-3" onClick={() => onDone(picked)}>
          <i className="bi bi-check2 me-1" aria-hidden="true" />Done ({picked.length})
        </button>
      </div>
    </FormDialog>
  );
}
