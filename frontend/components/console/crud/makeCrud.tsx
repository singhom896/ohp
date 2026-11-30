"use client";

// Builds the three page components of a standard module from its configs:
//   List   -> /admin/<module>
//   Create -> /admin/<module>/create
//   Edit   -> /admin/<module>/edit?id=5   (query param, not a [id] segment:
//             with cacheComponents a dynamic segment would suspend the shared
//             layout's usePathname; pages wrap Edit in <Suspense>)
// Export each component separately - server pages cannot "dot into" a client module.
import { useLayoutEffect, useState } from "react";
import { useSearchParams } from "next/navigation";
import ResourceList from "./ResourceList";
import ResourceForm from "./ResourceForm";
import type { FormConfig, ListConfig } from "./types";

type Row = { id: number; status?: number } & Record<string, unknown>;

/**
 * A key that changes whenever the page is left. With cacheComponents Next.js
 * hides a page instead of unmounting it, so without this a form would come back
 * with the values, chosen file and errors of the previous visit.
 */
function useVisitKey(): number {
  const [visit, setVisit] = useState(0);
  useLayoutEffect(() => () => setVisit((n) => n + 1), []);
  return visit;
}

export function makeCrud<T extends Row>(list: ListConfig<T>, form?: FormConfig) {
  function List() {
    return <ResourceList<T> {...list} />;
  }
  function Create() {
    const visit = useVisitKey();
    return <ResourceForm key={visit} config={form!} id={null} />;
  }
  function Edit() {
    const visit = useVisitKey();
    const raw = Number(useSearchParams().get("id"));
    return <ResourceForm key={`${raw}-${visit}`} config={form!} id={Number.isInteger(raw) && raw > 0 ? raw : null} />;
  }
  return { List, Create, Edit };
}
