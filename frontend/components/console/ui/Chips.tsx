/** Art forms / languages as chips; more than `max` are summed up as "+N". */
export default function Chips({ names, max = 3 }: { names: string[]; max?: number }) {
  if (!names.length) return <>—</>;
  const rest = names.slice(max);
  return (
    <span className="pt-chips">
      {names.slice(0, max).map((n) => <span key={n}>{n}</span>)}
      {rest.length > 0 && <span className="more" title={rest.join(", ")}>+{rest.length}<span className="visually-hidden"> more: {rest.join(", ")}</span></span>}
    </span>
  );
}
