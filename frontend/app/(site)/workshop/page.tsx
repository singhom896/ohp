// /workshop - Workshops added by the Ministry / ZCCs in the console (/admin/workshops),
// shown publicly (no login): active Upcoming / Past workshops with filters.
import type { Metadata } from "next";
import Link from "next/link";
import { Suspense } from "react";
import PageHero from "@/components/site/pages/PageHero";
import ArtFormFilter from "@/components/site/pages/ArtFormFilter";
import Pager, { one } from "@/components/site/pages/Pager";
import { getWorkshops } from "@/lib/api/pages";
import { MINISTRY_NAME } from "@/lib/site";

export const metadata: Metadata = { title: "Workshops" };

type Props = { searchParams: Promise<Record<string, string | string[] | undefined>> };

const STATE_LABEL = { upcoming: "Upcoming", ongoing: "Ongoing", completed: "Completed" } as const;

export default function WorkshopsPage({ searchParams }: Props) {
  return (
    <main id="main-content" className="op-page">
      <PageHero title="Workshops" intro={`Workshops for artists organised by the ${MINISTRY_NAME} and the Zonal Cultural Centres.`} />
      <div className="container">
        <Suspense fallback={<div className="op-loading">Loading workshops…</div>}>
          <WorkshopList searchParams={searchParams} />
        </Suspense>
      </div>
    </main>
  );
}

async function WorkshopList({ searchParams }: Props) {
  const sp = await searchParams;
  const type = one(sp.type) === "past" ? "past" : "upcoming";
  const q = { type, search: one(sp.search), art_form: one(sp.art_form), sub_art_form: one(sp.sub_art_form), state_id: one(sp.state_id), page: one(sp.page) };
  const data = await getWorkshops(q);
  const filters = { search: q.search, art_form: q.art_form, sub_art_form: q.sub_art_form, state_id: q.state_id };
  const tabHref = (t: string) => `/workshop?${new URLSearchParams(Object.entries({ ...filters, type: t }).filter((e): e is [string, string] => !!e[1]))}`;

  return (
    <>
      <div className="op-tabs" role="tablist" aria-label="Workshops">
        <Link role="tab" aria-selected={type === "upcoming"} className={type === "upcoming" ? "on" : ""} href={tabHref("upcoming")}>
          <i className="bi bi-calendar-event" aria-hidden="true" /> Upcoming Workshops
        </Link>
        <Link role="tab" aria-selected={type === "past"} className={type === "past" ? "on" : ""} href={tabHref("past")}>
          <i className="bi bi-clock-history" aria-hidden="true" /> Past Workshops
        </Link>
      </div>

      <form className="op-filters op-filters-artists" method="get" role="search">
        <input type="hidden" name="type" value={type} />
        <label className="op-field op-grow">
          <span>Workshop or venue</span>
          <span className="op-input"><i className="bi bi-search" aria-hidden="true" /><input type="search" name="search" defaultValue={q.search} placeholder="Search workshops…" /></span>
        </label>
        <ArtFormFilter key={`${q.art_form ?? ""}-${q.sub_art_form ?? ""}`} artForms={data?.art_forms ?? []} subArtForms={data?.sub_art_forms ?? []} artForm={q.art_form} subArtForm={q.sub_art_form} />
        <label className="op-field">
          <span>State / UT</span>
          <select name="state_id" defaultValue={q.state_id ?? ""}>
            <option value="">All States / UTs</option>
            {data?.states.map((s) => <option key={s.id} value={s.id}>{s.name}</option>)}
          </select>
        </label>
        <div className="op-actions">
          <button type="submit" className="op-btn">Search</button>
          <a className="op-btn op-btn-ghost" href={`/workshop?type=${type}`}>Reset</a>
        </div>
      </form>

      {!data || !data.items.length ? (
        <p className="op-empty">{type === "past" ? "No past workshops found." : "No upcoming workshops right now. Please check back soon."}</p>
      ) : (
        <>
          <div className="pop-grid">
            {data.items.map((w) => (
              <article key={w.id} className="pop-card">
                <span className="pop-tag">{STATE_LABEL[w.state]}</span>
                <h3>{w.title}</h3>
                <span className="pop-org"><i className="bi bi-building" aria-hidden="true" /> {w.added_by}</span>
                <ul>
                  <li><i className="bi bi-calendar3" aria-hidden="true" /> {w.when}</li>
                  <li>
                    <i className="bi bi-geo-alt" aria-hidden="true" /> {[w.venue, w.district_name, w.state_name].filter(Boolean).join(", ")}
                    {w.map_url && <> · <a href={w.map_url} target="_blank" rel="noopener noreferrer">Map</a></>}
                  </li>
                  {w.art_forms.length > 0 && <li><i className="bi bi-palette" aria-hidden="true" /> {w.art_forms.join(", ")}</li>}
                  {w.seats && <li><i className="bi bi-people" aria-hidden="true" /> {w.seats} seats</li>}
                  {w.contact_person && <li><i className="bi bi-person" aria-hidden="true" /> {w.contact_person}</li>}
                  {w.contact_mobile && <li><i className="bi bi-telephone" aria-hidden="true" /> <a href={`tel:${w.contact_mobile}`}>{w.contact_mobile}</a></li>}
                  {w.contact_email && <li><i className="bi bi-envelope" aria-hidden="true" /> <a href={`mailto:${w.contact_email}`}>{w.contact_email}</a></li>}
                </ul>
                {w.description && <p className="pop-pre">{w.description}</p>}
                {w.attachment_url && (
                  <a className="pop-more" href={w.attachment_url} target="_blank" rel="noopener noreferrer">
                    <i className="bi bi-paperclip" aria-hidden="true" /> View attachment
                  </a>
                )}
              </article>
            ))}
          </div>
          <Pager meta={data.meta} basePath="/workshop" query={{ ...q, page: undefined }} />
        </>
      )}
    </>
  );
}
