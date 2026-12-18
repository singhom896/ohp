"use client";

// Builds the three page components of a standard module from its configs:
//   List   -> /admin/<module>
//   Create -> /admin/<module>/create
//   Edit   -> /admin/<module>/edit?id=5   (query param, not a [id] segment:
//             with cacheComponents a dynamic segment would suspend the shared
//             layout's usePathname; pages wrap Edit in <Suspense>)
// Export each component separately - server pages cannot "dot into" a client module.
import { useLayoutEffect, useMemo, useState } from "react";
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

/**
 * Create form opened from a child list (/menus?parent_id=52): Back and save return
 * to that list, and the new item starts with that parent (form field "parent").
 * Edit forms use the item's own parent instead (FormConfig.childLists).
 */
function useParentForm(form: FormConfig, parentId?: string | null): FormConfig {
  return useMemo(
    () => (parentId ? { ...form, listHref: `${form.listHref}?parent_id=${parentId}`, defaults: { ...form.defaults, parent: parentId } } : form),
    [form, parentId]
  );
}

export function makeCrud<T extends Row>(list: ListConfig<T>, form?: FormConfig) {
  function List() {
    return <ResourceList<T> {...list} />;
  }
  function Create({ parentId }: { parentId?: string | null }) {
    const visit = useVisitKey();
    const config = useParentForm(form!, parentId);
    return <ResourceForm key={visit} config={config} id={null} />;
  }
  function Edit() {
    const visit = useVisitKey();
    const raw = Number(useSearchParams().get("id"));
    return <ResourceForm key={`${raw}-${visit}`} config={form!} id={Number.isInteger(raw) && raw > 0 ? raw : null} />;
  }
  return { List, Create, Edit };
}
