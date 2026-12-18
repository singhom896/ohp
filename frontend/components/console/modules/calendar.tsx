"use client";

// Availability calendar.
//   MyCalendar            /artist/calendar: the artist marks the days they can / cannot perform
//   AvailabilityCalendar  read-only month on the artist profile seen by Engagement Partners
// Backend: Artist\CalendarController, Partner\ArtistSearchController::calendar.
import { useState } from "react";
import { http } from "@/lib/api/http";
import { formatTime } from "@/lib/time";
import { useConsole } from "@/context/ConsoleContext";
import { useApiData } from "../crud/useApi";
import { formatDate } from "../crud/common";
import PageBand from "../ui/PageBand";
import { ErrorBox, Loader } from "../ui/PageHeader";
import { failure, success } from "../ui/alerts";
import { TextInput } from "../ui/fields";
import { Panel } from "./bookings";

type DayStatus = "available" | "unavailable";
type Day = { date: string; status: DayStatus; note?: string | null };
type Booking = { id: number; title: string; start: string; end: string; time: string | null; place: string; status: string; dates: string[] };
type Base = { month: string; today: string; last_day: string; months_ahead?: number; days: Day[] };
type MyData = Base & { bookings: Booking[] };
type PublicData = Base & { booked: string[] };

const WEEKDAYS = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"];
const LABEL = { available: "Available", unavailable: "Not available", booked: "Booked", none: "Not set" } as const;
type Kind = keyof typeof LABEL;

const pad = (n: number) => String(n).padStart(2, "0");
const iso = (d: Date) => `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`;
const parse = (s: string) => { const [y, m, d] = s.split("-").map(Number); return new Date(y, m - 1, d ?? 1); };
const shift = (month: string, by: number) => { const d = parse(month); return iso(new Date(d.getFullYear(), d.getMonth() + by, 1)).slice(0, 7); };
const monthLabel = (month: string) => parse(month).toLocaleDateString("en-IN", { month: "long", year: "numeric" });
const weekend = (date: string) => [0, 6].includes(parse(date).getDay());

/** Every date of the month; null = empty cell before the 1st (weeks start on Monday). */
function cellsOf(month: string): (string | null)[] {
  const first = parse(month);
  const total = new Date(first.getFullYear(), first.getMonth() + 1, 0).getDate();
  return [...Array<null>((first.getDay() + 6) % 7).fill(null), ...Array.from({ length: total }, (_, i) => `${month}-${pad(i + 1)}`)];
}

function MonthNav({ month, last, onChange }: { month: string; last?: string; onChange: (m: string) => void }) {
  return (
    <div className="cal-nav">
      <button type="button" className="btn btn-outline-primary" aria-label="Previous month" onClick={() => onChange(shift(month, -1))}><i className="bi bi-chevron-left" /></button>
      <b aria-live="polite">{monthLabel(month)}</b>
      <button type="button" className="btn btn-outline-primary" aria-label="Next month" disabled={!!last && month >= last.slice(0, 7)} onClick={() => onChange(shift(month, 1))}><i className="bi bi-chevron-right" /></button>
    </div>
  );
}

function Legend() {
  return <ul className="cal-legend">{(Object.keys(LABEL) as Kind[]).map((k) => <li key={k}><span className={`cal-dot ${k}`} aria-hidden="true" />{LABEL[k]}</li>)}</ul>;
}

function Grid({ month, render }: { month: string; render: (date: string) => React.ReactNode }) {
  return (
    <div className="cal-grid">
      {WEEKDAYS.map((w) => <div key={w} className="cal-week" aria-hidden="true">{w}</div>)}
      {cellsOf(month).map((d, i) => (d ? render(d) : <span key={`e${i}`} />))}
    </div>
  );
}

/** /artist/calendar */
export function MyCalendar() {
  const { can } = useConsole();
  const canEdit = can("/calendar", "edit");
  const [chosen, setMonth] = useState(""); // "" = current month, decided by the server
  const [picked, setPicked] = useState<string[]>([]);
  const [from, setFrom] = useState("");
  const [to, setTo] = useState("");
  const [note, setNote] = useState("");
  const [busy, setBusy] = useState(false);
  const { data, error, loading, reload } = useApiData<MyData>(`/artist/calendar${chosen ? `?month=${chosen}` : ""}`);
  const month = chosen || data?.month || "";

  const ready = !!data && data.month === month;
  const days = new Map(ready ? data.days.map((d) => [d.date, d]) : []);
  const bookings = new Map(ready ? data.bookings.flatMap((b) => b.dates.map((d) => [d, b] as const)) : []);
  const today = data?.today ?? "";
  const last = data?.last_day ?? "";
  const ahead = data?.months_ahead ?? 3;
  const monthsText = ahead === 1 ? "month" : `${ahead} months`;
  const open = (d: string) => canEdit && ready && d >= today && d <= last && !bookings.has(d);
  const kindOf = (d: string): Kind => (bookings.has(d) ? "booked" : days.get(d)?.status ?? "none");
  const monthDays = (month ? cellsOf(month) : []).filter((d): d is string => !!d);
  const count = (k: Kind) => monthDays.filter((d) => kindOf(d) === k).length;
  const toggle = (d: string) => setPicked((p) => (p.includes(d) ? p.filter((x) => x !== d) : [...p, d]));
  const add = (list: string[]) => setPicked((p) => [...new Set([...p, ...list])]);

  function addRange(start = from, endDate = to) {
    const list: string[] = [];
    const end = parse(endDate);
    for (let d = parse(start); d <= end; d = new Date(d.getFullYear(), d.getMonth(), d.getDate() + 1)) list.push(iso(d));
    // Booked days of other months are skipped by the server when saving.
    add(list.filter((d) => !bookings.has(d)));
    setMonth(start.slice(0, 7));
  }

  async function save(status: DayStatus | "clear") {
    setBusy(true);
    try {
      const res = await http.put("/artist/calendar", { dates: picked, status, note: status === "clear" ? null : note.trim() || null });
      setPicked([]);
      setNote("");
      reload();
      await success(res.message, status === "clear" ? "Cleared!" : "Saved!", status === "clear" ? "info" : "success");
    } catch (e) {
      await failure(e);
    } finally {
      setBusy(false);
    }
  }

  const rangeOk = !!from && !!to && from <= to && from >= today && (!last || to <= last);
  if (!month) return <div className="container-fluid ar-page ar-page-full pt-page"><PageBand title="My Calendar" icon="bi-calendar3" />{error ? <ErrorBox message={error} /> : <Loader />}</div>;
  return (
    <div className="container-fluid ar-page ar-page-full pt-page">
      <PageBand title="My Calendar" icon="bi-calendar3" subtitle="Mark the days you can perform. Engagement Partners see your availability on your profile when they look for artists." />
      <ErrorBox message={error} />
      <div className="row g-3">
        <div className="col-lg-8">
          <Panel icon="bi-calendar3" title="Availability" action={<MonthNav month={month} last={last} onChange={setMonth} />}>
            {!ready && loading ? <Loader /> : (
              <Grid month={month} render={(d) => {
                const k = kindOf(d);
                const on = picked.includes(d);
                const tip = bookings.get(d)?.title ?? days.get(d)?.note;
                return (
                  <button key={d} type="button" disabled={!open(d)} aria-pressed={on} title={tip ?? undefined} onClick={() => toggle(d)}
                    aria-label={`${formatDate(d)}, ${LABEL[k]}${tip ? `, ${tip}` : ""}`}
                    className={`cal-day ${k}${on ? " on" : ""}${d === today ? " today" : ""}${d < today ? " past" : ""}`}>
                    <b>{Number(d.slice(8))}</b>
                    {k !== "none" && <small>{LABEL[k]}</small>}
                    {tip && <em>{tip}</em>}
                  </button>
                );
              }} />
            )}
            <Legend />
          </Panel>
        </div>
        <div className="col-lg-4">
          {canEdit && (
            <Panel icon="bi-pencil-square" title="Set Availability">
              <p className="small text-muted mb-2">
                Click days in the calendar, or choose a date range. You can set availability for the next {monthsText}{last ? ` (until ${formatDate(last)})` : ""}.
              </p>
              <button type="button" className="btn btn-primary w-100 mb-2" disabled={!ready || !today || !last} onClick={() => addRange(today, last)}>
                <i className="bi bi-calendar-range me-1" aria-hidden="true" />Next {monthsText}
              </button>
              <div className="d-flex flex-wrap gap-2 mb-3">
                <button type="button" className="btn btn-sm btn-outline-primary" disabled={!ready} onClick={() => add(monthDays.filter(open))}>Whole month</button>
                <button type="button" className="btn btn-sm btn-outline-primary" disabled={!ready} onClick={() => add(monthDays.filter((d) => open(d) && weekend(d)))}>Weekends</button>
                <button type="button" className="btn btn-sm btn-outline-primary" disabled={!ready} onClick={() => add(monthDays.filter((d) => open(d) && !weekend(d)))}>Weekdays</button>
              </div>
              <div className="cal-range">
                <label>From<input type="date" className="form-control" value={from} min={today} max={last || undefined} onChange={(e) => setFrom(e.target.value)} /></label>
                <label>To<input type="date" className="form-control" value={to} min={from || today} max={last || undefined} onChange={(e) => setTo(e.target.value)} /></label>
                <button type="button" className="btn btn-outline-primary" disabled={!rangeOk} onClick={() => addRange()}>Select range</button>
              </div>
              <div className="cal-picked">
                <b>{picked.length}</b> {picked.length === 1 ? "day" : "days"} selected
                {picked.length > 0 && <button type="button" className="btn btn-sm btn-link" onClick={() => setPicked([])}>Unselect all</button>}
              </div>
              <div className="form-box mb-3">
                <TextInput name="note" label="Note" icon="bi-chat-text" value={note} onChange={setNote} maxLength={200} placeholder="e.g. Only evenings" help="Optional. Only you can see it." />
              </div>
              <div className="d-grid gap-2">
                <button type="button" className="btn btn-success" disabled={busy || !picked.length} onClick={() => save("available")}><i className="bi bi-check-circle me-1" />Mark Available</button>
                <button type="button" className="btn btn-danger" disabled={busy || !picked.length} onClick={() => save("unavailable")}><i className="bi bi-x-circle me-1" />Mark Not Available</button>
                <button type="button" className="btn btn-outline-secondary" disabled={busy || !picked.length} onClick={() => save("clear")}>Clear</button>
              </div>
            </Panel>
          )}
          <Panel icon="bi-bar-chart" title={monthLabel(month)}>
            <ul className="cal-counts">{(["available", "unavailable", "booked"] as const).map((k) => <li key={k}><span className={`cal-dot ${k}`} aria-hidden="true" />{LABEL[k]}<b>{count(k)}</b></li>)}</ul>
            {ready && data.bookings.length > 0 && (
              <ul className="pt-list mt-2">
                {data.bookings.map((b) => (
                  <li key={b.id}><b>{b.title}</b><span>{formatDate(b.start)}{b.end !== b.start ? ` to ${formatDate(b.end)}` : ""}{b.time ? `, ${formatTime(b.time)}` : ""}{b.place ? ` · ${b.place}` : ""}</span></li>
                ))}
              </ul>
            )}
          </Panel>
        </div>
      </div>
    </div>
  );
}

/** Read-only month for Engagement Partners (artist profile). */
export function AvailabilityCalendar({ artistId }: { artistId: number }) {
  const [chosen, setMonth] = useState(""); // "" = current month, decided by the server
  const { data, error } = useApiData<PublicData>(`/partner/artists/${artistId}/calendar${chosen ? `?month=${chosen}` : ""}`);
  const month = chosen || data?.month || "";
  const ready = !!data && data.month === month;
  const days = new Map(ready ? data.days.map((d) => [d.date, d.status]) : []);
  const booked = new Set(ready ? data.booked : []);
  if (!month) return error ? <ErrorBox message={error} /> : null;
  return (
    <Panel icon="bi-calendar3" title="Availability">
      <ErrorBox message={error} />
      <MonthNav month={month} last={data?.last_day} onChange={setMonth} />
      <div className="cal-mini">
        <Grid month={month} render={(d) => {
          const k: Kind = booked.has(d) ? "booked" : days.get(d) ?? "none";
          return (
            <div key={d} className={`cal-day ${k}${d === data?.today ? " today" : ""}${data && d < data.today ? " past" : ""}`} title={LABEL[k]}>
              <b>{Number(d.slice(8))}</b><span className="visually-hidden">{LABEL[k]}</span>
            </div>
          );
        }} />
      </div>
      <Legend />
    </Panel>
  );
}
