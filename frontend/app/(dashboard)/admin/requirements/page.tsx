import type { Metadata } from "next";
import { Suspense } from "react";
import { redirect } from "next/navigation";
import { Loader } from "@/components/console/ui/PageHeader";
import { RequirementList } from "@/components/console/modules/bookings";
import { CONSOLE_BASE } from "@/lib/console-base";

export const metadata: Metadata = { title: "My Opportunities" };

type SearchParams = Promise<Record<string, string | string[] | undefined>>;

// Search Artists was a tab of this page (?tab=artists); it has its own menu item now, so old links go there.
// searchParams is runtime data, so it is read inside <Suspense> (cacheComponents).
async function Opportunities({ searchParams }: { searchParams: SearchParams }) {
  const { tab, requirement } = await searchParams;
  if (tab === "artists") {
    const id = typeof requirement === "string" && /^\d+$/.test(requirement) ? requirement : null;
    redirect(`${CONSOLE_BASE}/find-artists${id ? `?requirement=${id}` : ""}`);
  }
  return <RequirementList />;
}

export default function Page({ searchParams }: { searchParams: SearchParams }) {
  return (
    <Suspense fallback={<Loader />}>
      <Opportunities searchParams={searchParams} />
    </Suspense>
  );
}
