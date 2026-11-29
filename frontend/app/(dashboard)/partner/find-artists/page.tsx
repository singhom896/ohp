import { Suspense } from "react";
import { redirect } from "next/navigation";
import { Loader } from "@/components/console/ui/PageHeader";

type SearchParams = Promise<Record<string, string | string[] | undefined>>;

// Search Artists is now a tab of My Opportunities; keep old links (and ?requirement=) working.
// searchParams is runtime data, so it is read inside <Suspense> (cacheComponents).
async function Redirect({ searchParams }: { searchParams: SearchParams }): Promise<null> {
  const requirement = (await searchParams).requirement;
  const id = typeof requirement === "string" && /^\d+$/.test(requirement) ? requirement : null;
  redirect(`/partner/requirements?tab=artists${id ? `&requirement=${id}` : ""}`);
}

export default function Page({ searchParams }: { searchParams: SearchParams }) {
  return (
    <Suspense fallback={<Loader />}>
      <Redirect searchParams={searchParams} />
    </Suspense>
  );
}
