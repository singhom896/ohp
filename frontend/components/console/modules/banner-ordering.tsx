"use client";

// CMS Management -> Banner -> Manage Banner Ordering (/admin/banners/ordering).
// Drag and drop the home page banners; same look and behaviour as
// modules/menu-ordering.tsx (styles: .menu-ordering in console.css).
//   GET  /banners
//   POST /banners/reorder { ids: [id, ...] }
/* eslint-disable @next/next/no-img-element -- images come from the Laravel host */
import { useEffect, useRef, useState } from "react";
import { http } from "@/lib/api/http";
import { useConsole } from "@/context/ConsoleContext";
import { useApiData } from "../crud/useApi";
import PageHeader, { ErrorBox, Loader } from "../ui/PageHeader";
import { failure, success } from "../ui/alerts";
import { CONSOLE_BASE } from "@/lib/console-base";

type Banner = { id: number; title: string | null; status: number; image_url: string | null };

const titleOf = (b: Banner) => b.title || "Untitled banner";
const shape = (items: Banner[]) => items.map((b) => b.id).join(",");

export function BannerOrdering() {
  const { can } = useConsole();
  const canEdit = can("/banners", "edit");
  const { data, error, loading, reload } = useApiData<{ items: Banner[] }>("/banners");

  const [items, setItems] = useState<Banner[]>([]);
  const [seed, setSeed] = useState<unknown>(null);
  const [saving, setSaving] = useState(false);
  const dragIndex = useRef<number | null>(null);
  const [dragId, setDragId] = useState<number | null>(null);

  // Take a fresh copy whenever the server data changes (load, save).
  if (data && seed !== data) {
    setSeed(data);
    setItems(data.items);
  }

  const dirty = !!data && shape(items) !== shape(data.items);

  // Warn before leaving the page with unsaved changes.
  useEffect(() => {
    if (!dirty) return;
    const warn = (e: BeforeUnloadEvent) => e.preventDefault();
    window.addEventListener("beforeunload", warn);
    return () => window.removeEventListener("beforeunload", warn);
  }, [dirty]);

  const reorder = (from: number, to: number) =>
    setItems((list) => {
      if (from === to || to < 0 || to >= list.length) return list;
      const next = list.slice();
      next.splice(to, 0, ...next.splice(from, 1));
      return next;
    });

  const dragProps = (index: number, id: number): React.HTMLAttributes<HTMLDivElement> =>
    canEdit && !saving
      ? {
          draggable: true,
          onDragStart: (e) => {
            dragIndex.current = index;
            setDragId(id);
            e.dataTransfer.effectAllowed = "move";
            e.dataTransfer.setData("text/plain", String(id));
          },
          onDragOver: (e) => {
            const from = dragIndex.current;
            if (from === null) return;
            e.preventDefault();
            if (from !== index) {
              reorder(from, index);
              dragIndex.current = index;
            }
          },
          onDrop: (e) => e.preventDefault(),
          onDragEnd: () => {
            dragIndex.current = null;
            setDragId(null);
          },
        }
      : {};

  const save = async () => {
    setSaving(true);
    try {
      const res = await http.post("/banners/reorder", { ids: items.map((b) => b.id) });
      await success(res.message, "Saved!");
    } catch (e) {
      await failure(e);
    } finally {
      setSaving(false);
      reload();
    }
  };

  const active = items.filter((b) => b.status);

  return (
    <div className="container-fluid menu-ordering">
      <PageHeader title="Manage Banner Ordering" backHref={`${CONSOLE_BASE}/banners`} />

      <div className="mo-help">
        <i className="bi bi-info-circle me-2" aria-hidden="true" />
        <span>
          Drag the <i className="bi bi-grip-vertical" aria-hidden="true" /> handle (or use the arrows) to change the order of the home page
          banners, then click <b>Save Order</b>. Inactive banners are not shown on the website.
        </span>
      </div>

      <ErrorBox message={error} />
      {loading && !data ? (
        <Loader />
      ) : data ? (
        <div className="row g-4">
          <div className="col-xl-8">
            <div className="mo-list">
              {items.length === 0 && <div className="text-muted p-4 text-center">No banners found.</div>}
              {items.map((b, i) => (
                <div key={b.id} className="mo-group">
                  <div className={`mo-row${dragId === b.id ? " is-dragging" : ""}${b.status ? "" : " is-inactive"}`} {...dragProps(i, b.id)}>
                    {canEdit && <span className="mo-handle" title="Drag to reorder" aria-hidden="true"><i className="bi bi-grip-vertical" /></span>}
                    <span className="mo-pos">{i + 1}</span>
                    {b.image_url && <img className="mo-thumb" src={b.image_url} alt="" draggable={false} />}
                    <div className="mo-main">
                      <div className="mo-title">
                        {titleOf(b)}
                        {!b.status && <span className="badge bg-secondary ms-2">Inactive</span>}
                      </div>
                    </div>
                    {canEdit && (
                      <div className="mo-move">
                        <button type="button" className="btn btn-sm btn-light border" disabled={saving || i === 0} onClick={() => reorder(i, i - 1)} aria-label={`Move ${titleOf(b)} up`} title="Move up">
                          <i className="bi bi-arrow-up" />
                        </button>
                        <button type="button" className="btn btn-sm btn-light border" disabled={saving || i === items.length - 1} onClick={() => reorder(i, i + 1)} aria-label={`Move ${titleOf(b)} down`} title="Move down">
                          <i className="bi bi-arrow-down" />
                        </button>
                      </div>
                    )}
                  </div>
                </div>
              ))}
            </div>

            {canEdit && (
              <div className="mo-actions">
                <span className={`mo-state${dirty ? " dirty" : ""}`}>
                  <i className={`bi ${dirty ? "bi-exclamation-circle" : "bi-check-circle"} me-1`} aria-hidden="true" />
                  {dirty ? "Unsaved changes" : "Order is saved"}
                </span>
                <button type="button" className="border-btn rounded-2" onClick={() => setItems(data.items)} disabled={!dirty || saving}>
                  <i className="bi bi-arrow-counterclockwise me-1" /> Reset
                </button>
                <button type="button" className="theme-btn rounded-2 d-inline-flex align-items-center" onClick={save} disabled={!dirty || saving}>
                  {saving ? <><span className="spinner-border spinner-border-sm me-1" aria-hidden="true" />Saving…</> : <><i className="bi bi-check2 me-1" /> Save Order</>}
                </button>
              </div>
            )}
          </div>

          {/* The slides in website order (active banners only). */}
          <div className="col-xl-4">
            <div className="mo-preview">
              <div className="mo-preview-title"><i className="bi bi-eye me-2" aria-hidden="true" />Website preview</div>
              {active.length === 0 && <div className="text-muted small">No active banners.</div>}
              {active.map((b, i) => (
                <figure key={b.id} className="mo-slide">
                  {b.image_url && <img src={b.image_url} alt="" />}
                  <figcaption>{i + 1}. {titleOf(b)}</figcaption>
                </figure>
              ))}
            </div>
          </div>
        </div>
      ) : null}
    </div>
  );
}
