"use client";

// Artist Registration Preview -> Call for Performance (physical / online). Required before a ZCC rejects (approval does not need one) (optional for Admin / Ministry).
// API: POST /artists/{id}/performance, PATCH /artists/{id}/performance/{callId}.
import { useState } from "react";
import { http } from "@/lib/api/http";
import { ApiError } from "@/lib/api/client";
import { FormErrorNote, SelectInput, TextArea, TextInput } from "../ui/fields";
import { liveCheck, todayIso, validateBeforeSubmit } from "@/lib/form-check";
import { failure, promptText, success } from "../ui/alerts";

export type PerformanceCall = {
  id: number;
  mode: "physical" | "online";
  date: string;
  time: string;
  when: string;
  is_past: boolean;
  venue: string | null;
  meeting_link: string | null;
  instructions: string | null;
  status: "scheduled" | "completed" | "cancelled";
  remarks?: string | null;
};

const BADGE = { scheduled: "bg-warning text-dark", completed: "bg-success", cancelled: "bg-secondary" };
const LABEL = { scheduled: "Scheduled", completed: "Completed", cancelled: "Cancelled" };
const EMPTY = { mode: "physical", date: "", time: "", venue: "", meeting_link: "", instructions: "" };

/** Mode, date, venue / link and instructions of a call (also used on the artist's My Application). */
export function PerformanceDetails({ call }: { call: PerformanceCall }) {
  return (
    <>
      <div><b>{call.mode === "online" ? "Online" : "Physical"}</b> · {call.when}</div>
      {call.venue && <div style={{ whiteSpace: "pre-line" }}>Venue: {call.venue}</div>}
      {call.meeting_link && <div className="text-break">Link: <a href={call.meeting_link} target="_blank" rel="noopener noreferrer">{call.meeting_link}</a></div>}
      {call.instructions && <div style={{ whiteSpace: "pre-line" }}>Instructions: {call.instructions}</div>}
    </>
  );
}

export function PerformancePanel({ artistId, calls, canSchedule, canClose, onChanged }: {
  artistId: number; calls: PerformanceCall[]; canSchedule: boolean; canClose: boolean; onChanged: () => void;
}) {
  const open = calls.find((c) => c.status === "scheduled");
  const [form, setForm] = useState<typeof EMPTY | null>(null);
  const [errors, setErrors] = useState<Record<string, string[]>>({});
  const [busy, setBusy] = useState(false);

  if (!calls.length && !canSchedule) return null;
  const set = (k: keyof typeof EMPTY) => (val: string) => setForm((f) => (f ? { ...f, [k]: val } : f));
  const err = (k: string) => errors[k]?.[0];

  const start = () => {
    setErrors({});
    setForm(open
      ? { mode: open.mode, date: open.date, time: open.time, venue: open.venue ?? "", meeting_link: open.meeting_link ?? "", instructions: open.instructions ?? "" }
      : EMPTY);
  };

  async function save(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();
    const extra: Record<string, string[]> = {};
    if (form?.date && form.time && new Date(`${form.date}T${form.time}`) <= new Date()) extra.time = ["Choose a date and time in the future."];
    if (!validateBeforeSubmit(e.currentTarget, setErrors, { extra })) return;
    setBusy(true);
    setErrors({});
    try {
      const res = await http.post(`/artists/${artistId}/performance`, form);
      setForm(null);
      await success(res.message, "Saved!");
      onChanged();
    } catch (ex) {
      if (ex instanceof ApiError && Object.keys(ex.errors).length && !ex.errors.status) setErrors(ex.errors);
      else await failure(ex);
    } finally {
      setBusy(false);
    }
  }

  async function close(status: "completed" | "cancelled") {
    if (!open) return;
    const remarks = status === "completed"
      ? await promptText("Performance completed", "Notes on the performance (optional, not shown to the artist)", false)
      : await promptText("Cancel performance", "Reason (sent to the artist)", true);
    if (remarks === null) return;
    setBusy(true);
    try {
      const res = await http.patch(`/artists/${artistId}/performance/${open.id}`, { status, remarks });
      await success(res.message, status === "completed" ? "Completed!" : "Cancelled!", status === "completed" ? "success" : "alert");
      onChanged();
    } catch (ex) {
      await failure(ex);
    } finally {
      setBusy(false);
    }
  }

  return (
    <section className="border rounded-3 p-3 mt-3 small" aria-label="Performance">
      <div className="fw-bold mb-2"><i className="bi bi-mic me-1" aria-hidden="true" />Performance</div>
      {calls.map((c) => (
        <div key={c.id} className="border-bottom pb-2 mb-2">
          <span className={`badge ${BADGE[c.status]}`}>{LABEL[c.status]}</span>
          <PerformanceDetails call={c} />
          {c.remarks && <div style={{ whiteSpace: "pre-line" }}>{c.status === "cancelled" ? "Reason" : "Notes"}: {c.remarks}</div>}
        </div>
      ))}

      {form ? (
        <form onSubmit={save} noValidate className="d-grid gap-2" {...liveCheck(setErrors)}>
          <FormErrorNote errors={errors} className="mb-0" />
          <div><SelectInput name="mode" label="Mode" required value={form.mode} onChange={set("mode")} error={err("mode")}
            options={[{ value: "physical", label: "Physical" }, { value: "online", label: "Online" }]} /></div>
          <div><TextInput name="date" label="Date" type="date" required min={todayIso()} value={form.date} onChange={set("date")} error={err("date")} /></div>
          <div><TextInput name="time" label="Time" type="time" required value={form.time} onChange={set("time")} error={err("time")} /></div>
          {form.mode === "online" ? (
            <div><TextInput name="meeting_link" label="Meeting Link" type="url" placeholder="https://" required pattern="https://.+" title="Enter a meeting link starting with https://." maxLength={2048} value={form.meeting_link} onChange={set("meeting_link")} error={err("meeting_link")} /></div>
          ) : (
            <div><TextArea name="venue" label="Venue" required rows={2} maxLength={500} value={form.venue} onChange={set("venue")} error={err("venue")} /></div>
          )}
          <div><TextArea name="instructions" label="Instructions" rows={3} maxLength={2000} value={form.instructions} onChange={set("instructions")} error={err("instructions")} help="Optional. Sent to the artist." /></div>
          <button type="submit" className="btn btn-primary" disabled={busy}>{busy ? "Sending…" : open ? "Reschedule and inform artist" : "Send invitation"}</button>
          <button type="button" className="btn btn-outline-secondary" disabled={busy} onClick={() => setForm(null)}>Close</button>
        </form>
      ) : (
        <div className="d-grid gap-2">
          {open && canClose && open.is_past && (
            <button type="button" className="btn btn-sm btn-success" disabled={busy} onClick={() => close("completed")}>Mark Completed</button>
          )}
          {canSchedule && (
            <button type="button" className="btn btn-sm btn-outline-primary" disabled={busy} onClick={start}>
              {open ? "Reschedule" : "Call for Performance"}
            </button>
          )}
          {open && canClose && (
            <button type="button" className="btn btn-sm btn-outline-danger" disabled={busy} onClick={() => close("cancelled")}>Cancel Performance</button>
          )}
        </div>
      )}
    </section>
  );
}
