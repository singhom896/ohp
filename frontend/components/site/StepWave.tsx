// The steps on About Us: a numbered CMS list drawn along a horizontal wave.
// The text still comes from CMS Management -> Content. On phones and small
// tablets the steps are stacked (styles: "Step wave" in frontend.css).
import type { CSSProperties } from "react";

/**
 * Splits sanitised CMS HTML at its first numbered list. Null when there is no
 * plain list of 3 to 6 items; the page then shows the list in the normal way.
 */
export function splitSteps(html: string): { before: string; steps: string[]; after: string } | null {
  const list = /<ol[^>]*>([\s\S]*?)<\/ol>/.exec(html);
  if (!list || /<[ou]l\b/.test(list[1])) return null;
  const steps = [...list[1].matchAll(/<li[^>]*>([\s\S]*?)<\/li>/g)].map((m) => m[1]);
  if (steps.length < 3 || steps.length > 6) return null;
  return { before: html.slice(0, list.index), steps, after: html.slice(list.index + list[0].length) };
}

// Same numbers as --wave and --edge in frontend.css.
const HEIGHT = 320;
const CREST = 42;
const TROUGH = HEIGHT - CREST;

/**
 * Wave through the middle of every 200-unit column: up, down, up, ... The bends
 * are wide and the sides steep, so the text of a step fits inside its bend.
 */
function wavePath(count: number) {
  const y = (i: number) => (i % 2 ? TROUGH : CREST);
  const mid = HEIGHT / 2;
  const end = count * 200;
  let d = `M0 ${mid} C2 ${mid - 85} 20 ${CREST} 100 ${CREST}`;
  for (let i = 1; i < count; i++) {
    const x = i * 200 + 100;
    d += ` C${x - 45} ${y(i - 1)} ${x - 155} ${y(i)} ${x} ${y(i)}`;
  }
  return `${d} C${end - 20} ${y(count - 1)} ${end - 2} ${count % 2 ? mid - 85 : mid + 85} ${end} ${mid}`;
}

export default function StepWave({ steps }: { steps: string[] }) {
  const d = wavePath(steps.length);
  return (
    <div className="step-wave" style={{ "--steps": steps.length } as CSSProperties}>
      <svg viewBox={`0 0 ${steps.length * 200} ${HEIGHT}`} preserveAspectRatio="none" aria-hidden="true">
        <defs>
          <linearGradient id="step-wave-line" gradientUnits="userSpaceOnUse" x1="0" y1="0" x2={steps.length * 200} y2="0">
            <stop offset="0" stopColor="#7c1d3e" />
            <stop offset="1" stopColor="#d9782d" />
          </linearGradient>
        </defs>
        <path d={d} className="sw-band" />
        <path d={d} className="sw-line" stroke="url(#step-wave-line)" />
      </svg>
      <ol>
        {steps.map((html, i) => (
          <li key={i} className={i % 2 ? "is-down" : "is-up"}>
            <span className="sw-num" aria-hidden="true">{i + 1}</span>
            <div className="sw-text" dangerouslySetInnerHTML={{ __html: html }} />
          </li>
        ))}
      </ol>
    </div>
  );
}
