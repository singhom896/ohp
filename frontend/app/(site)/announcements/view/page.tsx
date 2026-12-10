// /announcements/view?id=3 - one announcement: details, who posted it, link and attachment.
import type { Metadata } from "next";
import Link from "next/link";
import { Suspense } from "react";
import CmsHtml from "@/components/site/CmsHtml";
import PageHero from "@/components/site/pages/PageHero";
import { fmtDate, one } from "@/components/site/pages/Pager";
import { getAnnouncement } from "@/lib/api/public";

export const metadata: Metadata = { title: "Announcement" };

const escapeHtml = (s: string) => s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");

type Props ={ searchParams: Promise<Record<string, string | string[] | undefined>> };

export default function AnnouncementViewPage({ searchParams }: Props) {
  return (
    <main id="main-content" className="op-page">
      <Suspense fallback={<div className="container op-loading">Loading announcement…</div>}>
        <AnnouncementBody searchParams={searchParams} />
      </Suspense>
    </main>
  );
}

async function AnnouncementBody({ searchParams }: Props) {
  const id = Number(one((await searchParams).id)) || 0;
  const a = id ? await getAnnouncement(id) : null;
  const crumbs = [{ label: "Announcements", href: "/announcements" }];

  if (!a) {
    return (
      <>
        <PageHero title="Announcement not found" crumbs={crumbs} />
        <div className="container">
          <p className="op-empty">This announcement is not available. <Link href="/announcements">See all announcements</Link>.</p>
        </div>
      </>
    );
  }

  return (
    <>
      <PageHero title={a.title} crumbs={crumbs} />
      <div className="container op-detail">
        <aside className="op-detail-side">
          <dl className="op-facts">
            <dt>Posted by</dt>
            <dd>{a.posted_by}</dd>
            <dt>Published on</dt>
            <dd>{fmtDate(a.date)}</dd>
            {a.until && (<><dt>Valid until</dt><dd>{fmtDate(a.until)}</dd></>)}
          </dl>
          {a.is_new && <span className="op-status up">New</span>}
        </aside>
        <div className="op-detail-main">
          <article className="cms-card op-card-flat">
            <h2 className="op-h2">Details</h2>
            {/* CKEditor HTML, sanitised by CmsHtml. Older plain-text details are shown as one paragraph. */}
            {a.body ? <CmsHtml html={/<[a-z][\s\S]*>/i.test(a.body) ? a.body : `<p>${escapeHtml(a.body)}</p>`} /> : <p>No further details.</p>}
            {(a.link_url || a.attachment) && (
              <div className="an-detail-actions">
                {a.link_url && (
                  <a href={a.link_url} target="_blank" rel="noopener noreferrer" className="theme-btn rounded-2 d-inline-flex align-items-center">
                    <i className="bi bi-box-arrow-up-right me-1" aria-hidden="true" /> Open link
                  </a>
                )}
                {a.attachment && (
                  <a href={a.attachment} target="_blank" rel="noopener noreferrer" className="border-btn rounded-2">
                    <i className="bi bi-paperclip me-1" aria-hidden="true" /> View attachment
                  </a>
                )}
              </div>
            )}
          </article>
          <p className="mt-3"><Link href="/announcements"><i className="bi bi-arrow-left" aria-hidden="true" /> All announcements</Link></p>
        </div>
      </div>
    </>
  );
}
