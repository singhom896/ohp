"use client";

// Footer visitor count: GET /api/public/visitors (BFF -> Laravel).
// The first page of a browser session also counts the visit (POST .../hit);
// sessionStorage remembers it so page changes and reloads don't count again.
import { useEffect, useState } from "react";
import { http } from "@/lib/api/http";

const SESSION_KEY = "ohp_visit_counted";

// One request per page load, shared by every mount (React Strict Mode mounts twice in dev).
let pending: Promise<number> | null = null;

function loadTotal(): Promise<number> {
  if (pending) return pending;
  let counted = true;
  try {
    counted = sessionStorage.getItem(SESSION_KEY) === "1";
    if (!counted) sessionStorage.setItem(SESSION_KEY, "1");
  } catch {
    /* storage blocked: just show the count */
  }
  const req = counted
    ? http.get<{ total: number }>("/public/visitors")
    : http.post<{ total: number }>("/public/visitors/hit");
  pending = req.then((res) => res.data.total);
  pending.catch(() => {
    pending = null;
    if (!counted) try { sessionStorage.removeItem(SESSION_KEY); } catch { /* ignore */ }
  });
  return pending;
}

export default function VisitorCounter() {
  const [total, setTotal] = useState<number | null>(null);

  useEffect(() => {
    let alive = true;
    loadTotal()
      .then((n) => { if (alive) setTotal(n); })
      .catch(() => { /* hide the counter if the API is unreachable */ });
    return () => { alive = false; };
  }, []);

  if (total === null) return null;

  return (
    <div className="visitor-count" aria-live="polite">
      <i className="bi bi-people-fill" aria-hidden="true" />
      <span>Visitors</span>
      <b>{total.toLocaleString("en-IN")}</b>
    </div>
  );
}
