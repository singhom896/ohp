import { Suspense } from "react";
import { redirect } from "next/navigation";
import { Loader } from "@/components/console/ui/PageHeader";
import { CONSOLE_BASE } from "@/lib/console-base";

type SearchParams = Promise<Record<string, string | string[] | undefined>>;

// Artist profiles are under Search Artists (/partner/find-artists/view); keep old links working.
// searchParams is runtime data, so it is read inside <Suspense> (cacheComponents).
async function Redirect({ searchParams }: { searchParams: SearchParams }): Promise<null> {
  const sp = await searchParams;
  const num = (v: string | string[] | undefined) => (typeof v === "string" && /^\d+$/.test(v) ? v : null);
  const id = num(sp.id);
  const requirement = num(sp.requirement);
  const qs = [id && `id=${id}`, requirement && `requirement=${requirement}`].filter(Boolean).join("&");
  redirect(`${CONSOLE_BASE}/find-artists/view${qs ? `?${qs}` : ""}`);
}

export default function Page({ searchParams }: { searchParams: SearchParams }) {
  return (
    <Suspense fallback={<Loader />}>
      <Redirect searchParams={searchParams} />
    </Suspense>
  );
}
