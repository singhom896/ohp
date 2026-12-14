"use client";

// Artist Registration Preview -> Call for Performance (physical / online). A ZCC needs a completed one before approving or rejecting (optional for Admin / Ministry).
// API: POST /artists/{id}/performance, PATCH /artists/{id}/performance/{callId}.
import { useState } from "react";
import { http } from "@/lib/api/http";
import { ApiError } from "@/lib/api/client";
import { FormErrorNote, SelectInput, TextArea, TextInput } from "../ui/fields";
import { liveCheck, todayIso, validateBeforeSubmit } from "@/lib/form-check";
import { failure, promptText, success } from "../ui/alerts";
import FormDialog from "../ui/FormDialog";

export type PerformanceCall = {
  id: number;
  mode: "physical" | "online";
  date: string;
  time: string;
  when: string;
  is_past: boolean;
  art_centre_id?: number | null;
  venue: string | null;
  meeting_link: string | null;
  instructions: string | null;
  status: "scheduled" | "completed" | "cancelled";
  remarks?: string | null;
};

const BADGE = { scheduled: "bg-warning text-dark", completed: "bg-success", cancelled: "bg-secondary" };
const LABEL = { scheduled: "Scheduled", completed: "Completed", cancelled: "Cancelled" };
const EMPTY = { mode: "physical", date: "", time: "", art_centre_id: "", meeting_link: "", instructions: "" };

/** Active Performance Centre of the reviewer's ZCC (venue = name + address). */
export type PerformanceCentre = { id: number; name: string; venue: string };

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

/** The scheduled call that is still open (Mark Completed / Cancel / Reschedule). */
export const openCall = (calls: PerformanceCall[]) => calls.find((c) => c.status === "scheduled");

/** Performance calls of the artist; scheduling opens PerformanceScheduleDialog from the preview's action bar. */
export function PerformancePanel({ artistId, calls, canClose, onChanged }: {
  artistId: number; calls: PerformanceCall[]; canClose: boolean; onChanged: () => void;
}) {
  const open = openCall(calls);
  const [busy, setBusy] = useState(false);

  if (!calls.length) return null;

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

      {open && canClose && (
        <div className="d-flex flex-wrap gap-2">
          {open.is_past && (
            <button type="button" className="btn btn-sm btn-success" disabled={busy} onClick={() => close("completed")}>Mark Completed</button>
          )}
          <button type="button" className="btn btn-sm btn-outline-danger" disabled={busy} onClick={() => close("cancelled")}>Cancel Performance</button>
        </div>
      )}
    </section>
  );
}

/** Schedule (or reschedule the open) performance call, in a popup. */
type ScheduleProps = { artistId: number; open: PerformanceCall | undefined; centres: PerformanceCentre[]; onClose: () => void; onSaved: () => void };

export function PerformanceScheduleDialog(props: ScheduleProps) {
  return (
    <FormDialog title={props.open ? "Reschedule Performance" : "Performance Schedule"} icon="bi-calendar-event" onClose={props.onClose}>
      <ScheduleForm {...props} />
    </FormDialog>
  );
}

function ScheduleForm({ artistId, open, centres, onClose, onSaved }: ScheduleProps) {
  const [form, setForm] = useState<typeof EMPTY>(() => open
    ? {
        mode: open.mode, date: open.date, time: open.time, meeting_link: open.meeting_link ?? "", instructions: open.instructions ?? "",
        // A centre that is no longer active has to be chosen again.
        art_centre_id: open.art_centre_id && centres.some((c) => c.id === open.art_centre_id) ? String(open.art_centre_id) : "",
      }
    : EMPTY);
  const centre = centres.find((c) => String(c.id) === form.art_centre_id);
  const [errors, setErrors] = useState<Record<string, string[]>>({});
  const [busy, setBusy] = useState(false);
  const set = (k: keyof typeof EMPTY) => (val: string) => setForm((f) => ({ ...f, [k]: val }));
  const err = (k: string) => errors[k]?.[0];

  async function save(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();
    const extra: Record<string, string[]> = {};
    if (form.date && form.time && new Date(`${form.date}T${form.time}`) <= new Date()) extra.scheduled_at = ["Choose a date and time in the future."];
    if (!validateBeforeSubmit(e.currentTarget, setErrors, { extra })) return;
    setBusy(true);
    setErrors({});
    try {
      const res = await http.post(`/artists/${artistId}/performance`, form);
      await success(res.message, "Saved!");
      onSaved();
    } catch (ex) {
      if (ex instanceof ApiError && Object.keys(ex.errors).length && !ex.errors.status) setErrors(ex.errors);
      else await failure(ex);
    } finally {
      setBusy(false);
    }
  }

  return (
    <form onSubmit={save} noValidate {...liveCheck(setErrors)}>
      <FormErrorNote errors={errors} className="mb-2" />
      <div className="row g-2">
        <div className="col-md-6"><SelectInput name="mode" label="Mode" required value={form.mode} onChange={set("mode")} error={err("mode")}
          options={[{ value: "physical", label: "Physical" }, { value: "online", label: "Online" }]} /></div>
        {/* One date-and-time box; the API still receives date and time separately. */}
        <div className="col-md-6"><TextInput name="scheduled_at" label="Date & Time" type="datetime-local" required min={`${todayIso()}T00:00`} max="9999-12-31T23:59"
          value={form.date && form.time ? `${form.date}T${form.time}` : ""}
          onChange={(val) => { const [date = "", time = ""] = val.split("T"); setForm((f) => ({ ...f, date, time: time.slice(0, 5) })); }}
          error={err("scheduled_at") ?? err("date") ?? err("time")} /></div>
        <div className="col-md-6">
          {form.mode === "online" ? (
            <TextInput name="meeting_link" label="Meeting Link" type="url" placeholder="https://" required pattern="https://.+" title="Enter a meeting link starting with https://." maxLength={2048} value={form.meeting_link} onChange={set("meeting_link")} error={err("meeting_link")} />
          ) : (
            <>
              <SelectInput name="art_centre_id" label="Performance Centre" required placeholder={centres.length ? "Select Performance Centre" : "No Performance Centre available"}
                value={form.art_centre_id} onChange={set("art_centre_id")} error={err("art_centre_id")} disabled={!centres.length}
                options={centres.map((c) => ({ value: c.id, label: c.name }))} />
              {centre ? (
                <div className="form-text" style={{ whiteSpace: "pre-line" }}><i className="bi bi-geo-alt me-1" aria-hidden="true" />{centre.venue}</div>
              ) : !centres.length && (
                <div className="form-text text-danger">Add an active centre under Data Management &gt; Performance Centres first.</div>
              )}
            </>
          )}
        </div>
        <div className="col-md-6"><TextArea name="instructions" label="Instructions" rows={2} maxLength={2000} value={form.instructions} onChange={set("instructions")} error={err("instructions")} help="Optional. Sent to the artist." /></div>
      </div>
      <div className="d-flex gap-2 mt-2">
        <button type="submit" className="btn btn-primary btn-sm" disabled={busy}>{busy ? "Sending…" : open ? "Reschedule and inform artist" : "Send invitation"}</button>
        <button type="button" className="btn btn-outline-secondary btn-sm" disabled={busy} onClick={onClose}>Close</button>
      </div>
    </form>
  );
}
