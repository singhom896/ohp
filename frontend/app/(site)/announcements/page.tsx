// /announcements - every published announcement of the Ministry and the ZCCs
// (console: Announcements), newest first. Each opens /announcements/view?id=.
import type { Metadata } from "next";
import Link from "next/link";
import { Suspense } from "react";
import PageHero from "@/components/site/pages/PageHero";
import { fmtDate } from "@/components/site/pages/Pager";
import { getAnnouncements } from "@/lib/api/public";
import { MINISTRY_NAME } from "@/lib/site";

export const metadata: Metadata = { title: "Announcements" };

export default function AnnouncementsPage() {
  return (
    <main id="main-content" className="op-page">
      <PageHero title="Announcements" intro={`Important announcements from the ${MINISTRY_NAME} and the Zonal Cultural Centres.`} />
      <div className="container">
        <Suspense fallback={<div className="op-loading">Loading announcements…</div>}>
          <AnnouncementList />
        </Suspense>
      </div>
    </main>
  );
}

async function AnnouncementList() {
  const items = await getAnnouncements(true);
  if (!items.length) return <p className="op-empty">No announcements at the moment. Please check back soon.</p>;
  return (
    <ul className="an-cards">
      {items.map((a) => (
        <li key={a.id}>
          <Link href={`/announcements/view?id=${a.id}`} className="an-card">
            <span className="an-card-date">
              <i className="bi bi-calendar-event" aria-hidden="true" />
              <time dateTime={a.date}>{fmtDate(a.date)}</time>
            </span>
            <span className="an-card-main">
              <span className="an-card-title">
                {a.is_new && <span className="an-new">New</span>}
                {a.title}
              </span>
              {a.summary && <span className="an-card-body">{a.summary}</span>}
              <span className="an-card-by"><i className="bi bi-bank" aria-hidden="true" /> {a.posted_by}</span>
            </span>
            <i className="bi bi-chevron-right an-card-go" aria-hidden="true" />
          </Link>
        </li>
      ))}
    </ul>
  );
}
