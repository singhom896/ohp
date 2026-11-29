"use client";

// Engagement Partner "My Opportunities" (/partner/requirements): two tabs,
//   ?tab=opportunities (default)  my posted opportunities (bookings.tsx RequirementList)
//   ?tab=artists                  Search Artists (partner.tsx ArtistSearch; &requirement= preselects
//                                 the opportunity engagement requests are sent for)
// Search Artists used to be its own sidebar module (/find-artists).
import Link from "next/link";
import { useSearchParams } from "next/navigation";
import PageHeader from "../ui/PageHeader";
import { RequirementList } from "./bookings";
import { ArtistSearch } from "./partner";

const TABS = [
  { key: "opportunities", label: "My Opportunities", icon: "bi-megaphone" },
  { key: "artists", label: "Search Artists", icon: "bi-search" },
] as const;

export function MyOpportunities() {
  const params = useSearchParams();
  const tab = params.get("tab") === "artists" ? "artists" : "opportunities";
  const requirement = params.get("requirement");

  return (
    <>
      <div className="container-fluid">
        <PageHeader title={tab === "artists" ? "Search Artists" : "My Opportunities"} />
        <ul className="nav nav-tabs pt-tabs mb-3" role="tablist">
          {TABS.map((t) => {
            const href = t.key === "artists"
              ? `/partner/requirements?tab=artists${requirement ? `&requirement=${encodeURIComponent(requirement)}` : ""}`
              : "/partner/requirements";
            return (
              <li key={t.key} className="nav-item" role="presentation">
                <Link href={href} role="tab" aria-selected={tab === t.key} className={`nav-link${tab === t.key ? " active" : ""}`}>
                  <i className={`bi ${t.icon} me-2`} aria-hidden="true" />{t.label}
                </Link>
              </li>
            );
          })}
        </ul>
      </div>
      {tab === "artists" ? <ArtistSearch embedded /> : <RequirementList embedded />}
    </>
  );
}
