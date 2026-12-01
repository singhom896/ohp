/** "23:47" or "23:47:00" -> "11:47 PM". Text that is not a 24-hour time ("6:00 PM") is returned unchanged. */
export function formatTime(value: unknown): string {
  const text = String(value ?? "").trim();
  const m = /^([01]?\d|2[0-3]):([0-5]\d)(?::[0-5]\d)?$/.exec(text);
  if (!m) return text;
  const hour = Number(m[1]);
  return `${hour % 12 || 12}:${m[2]} ${hour < 12 ? "AM" : "PM"}`;
}
