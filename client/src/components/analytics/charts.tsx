// Small SVG charts for the analytics page. One series each (brand indigo), so
// no legend: the card title names what is plotted. Hover and keyboard focus
// show the values, and every chart has a table view, so nothing is hover-only.
import { useEffect, useRef, useState, type ReactNode } from "react";

const ACCENT = "#4f46e5";
const TRACK = "#e0e7ff";
const GRID = "#e2e8f0";
const INK_2 = "#475569";
const INK_3 = "#94a3b8";

/** Width of an element, kept up to date as the layout changes. */
function useWidth<T extends HTMLElement>() {
  const ref = useRef<T>(null);
  const [width, setWidth] = useState(0);
  useEffect(() => {
    if (!ref.current) return;
    const el = ref.current;
    setWidth(el.getBoundingClientRect().width);
    const observer = new ResizeObserver(([entry]) => setWidth(entry.contentRect.width));
    observer.observe(el);
    return () => observer.disconnect();
  }, []);
  return [ref, width] as const;
}

/** Round axis maximum and 3-4 clean ticks. */
function niceTicks(max: number) {
  if (max <= 0) return [0, 1];
  const rough = max / 4;
  const magnitude = 10 ** Math.floor(Math.log10(rough));
  const step = [1, 2, 5, 10].map((m) => m * magnitude).find((s) => s >= rough) ?? magnitude * 10;
  const ticks = [];
  for (let v = 0; v <= max + step * 0.001; v += step) ticks.push(Math.round(v));
  if (ticks[ticks.length - 1] < max) ticks.push(ticks[ticks.length - 1] + step);
  return ticks;
}

function shortDate(iso: string) {
  return new Date(`${iso}T00:00:00Z`).toLocaleDateString("en-US", { month: "short", day: "numeric", timeZone: "UTC" });
}

function Tooltip({ x, y, width, children }: { x: number; y: number; width: number; children: ReactNode }) {
  const left = Math.min(Math.max(x - 70, 0), Math.max(width - 140, 0));
  return (
    <div role="status" className="pointer-events-none absolute z-10 w-[140px] rounded-lg bg-white px-3 py-2 text-xs shadow-lift ring-1 ring-black/5"
         style={{ left, top: Math.max(y - 64, 0) }}>
      {children}
    </div>
  );
}

export type TimelinePoint = { date: string; count: number; cumulative: number };

/** Cumulative evaluations over time: the usage curve. */
export function UsageCurve({ data }: { data: TimelinePoint[] }) {
  const [ref, width] = useWidth<HTMLDivElement>();
  const [active, setActive] = useState<number | null>(null);
  const height = 220;
  const pad = { top: 16, right: 44, bottom: 28, left: 36 };
  const w = Math.max(width - pad.left - pad.right, 10);
  const h = height - pad.top - pad.bottom;
  const max = Math.max(...data.map((d) => d.cumulative), 1);
  const ticks = niceTicks(max);
  const top = ticks[ticks.length - 1];
  const x = (i: number) => pad.left + (data.length === 1 ? w / 2 : (i / (data.length - 1)) * w);
  const y = (v: number) => pad.top + h - (v / top) * h;
  const line = data.map((d, i) => `${i ? "L" : "M"}${x(i)},${y(d.cumulative)}`).join(" ");
  const area = `${line} L${x(data.length - 1)},${y(0)} L${x(0)},${y(0)} Z`;
  const last = data[data.length - 1];
  const labelIdx = data.length <= 3 ? data.map((_, i) => i) : [0, Math.floor((data.length - 1) / 2), data.length - 1];

  function onMove(clientX: number) {
    const box = ref.current?.getBoundingClientRect();
    if (!box) return;
    const rel = clientX - box.left - pad.left;
    const i = data.length === 1 ? 0 : Math.round((rel / w) * (data.length - 1));
    setActive(Math.min(Math.max(i, 0), data.length - 1));
  }

  return (
    <div ref={ref} className="relative" onPointerLeave={() => setActive(null)}>
      {width > 0 && (
        <svg width={width} height={height} role="img"
             aria-label={`Evaluations submitted over time: ${last.cumulative} in total from ${shortDate(data[0].date)} to ${shortDate(last.date)}`}
             onPointerMove={(e) => onMove(e.clientX)} tabIndex={0}
             onKeyDown={(e) => {
               if (e.key === "ArrowRight") setActive((a) => Math.min((a ?? -1) + 1, data.length - 1));
               if (e.key === "ArrowLeft") setActive((a) => Math.max((a ?? data.length) - 1, 0));
             }}
             onBlur={() => setActive(null)} className="block outline-none focus-visible:ring-2 focus-visible:ring-accent rounded-lg">
          {ticks.map((t) => (
            <g key={t}>
              <line x1={pad.left} x2={pad.left + w} y1={y(t)} y2={y(t)} stroke={GRID} strokeWidth={1} />
              <text x={pad.left - 8} y={y(t)} dy="0.35em" textAnchor="end" fontSize={11} fill={INK_3}>{t}</text>
            </g>
          ))}
          <path d={area} fill={ACCENT} fillOpacity={0.1} />
          <path d={line} fill="none" stroke={ACCENT} strokeWidth={2} strokeLinejoin="round" strokeLinecap="round" />
          {labelIdx.map((i) => (
            <text key={i} x={x(i)} y={height - 8} textAnchor={i === 0 && data.length > 1 ? "start" : i === data.length - 1 && data.length > 1 ? "end" : "middle"}
                  fontSize={11} fill={INK_3}>{shortDate(data[i].date)}</text>
          ))}
          <circle cx={x(data.length - 1)} cy={y(last.cumulative)} r={4.5} fill={ACCENT} stroke="#fff" strokeWidth={2} />
          <text x={x(data.length - 1) + 8} y={y(last.cumulative)} dy="0.35em" fontSize={12} fontWeight={600} fill="#0f172a">
            {last.cumulative}
          </text>
          {active !== null && (
            <g>
              <line x1={x(active)} x2={x(active)} y1={pad.top} y2={pad.top + h} stroke={INK_2} strokeWidth={1} />
              <circle cx={x(active)} cy={y(data[active].cumulative)} r={4.5} fill={ACCENT} stroke="#fff" strokeWidth={2} />
            </g>
          )}
        </svg>
      )}
      {active !== null && width > 0 && (
        <Tooltip x={x(active)} y={y(data[active].cumulative)} width={width}>
          <p className="font-semibold text-ink text-sm">{data[active].cumulative} total</p>
          <p className="text-ink-2">+{data[active].count} on {shortDate(data[active].date)}</p>
        </Tooltip>
      )}
    </div>
  );
}

/** Columns from a common baseline, one per category, value on the cap. */
export function ColumnChart({ data, label, height = 160, valueLabels = true }: {
  data: { key: string; label: string; value: number; tooltip?: string }[];
  label: string;
  height?: number;
  valueLabels?: boolean;
}) {
  const [ref, width] = useWidth<HTMLDivElement>();
  const [active, setActive] = useState<number | null>(null);
  const pad = { top: 18, right: 8, bottom: 24, left: 8 };
  const w = Math.max(width - pad.left - pad.right, 10);
  const h = height - pad.top - pad.bottom;
  const max = Math.max(...data.map((d) => d.value), 1);
  const band = w / Math.max(data.length, 1);
  const barW = Math.max(Math.min(24, band * 0.6), 2);
  // Label every column that has room (about 28px per label), thinning evenly.
  const showEvery = Math.ceil(data.length / Math.max(Math.floor(w / 28), 1));

  return (
    <div ref={ref} className="relative" onPointerLeave={() => setActive(null)}>
      {width > 0 && (
        <svg width={width} height={height} role="img" aria-label={label} className="block">
          <line x1={pad.left} x2={pad.left + w} y1={pad.top + h} y2={pad.top + h} stroke={GRID} strokeWidth={1} />
          {data.map((d, i) => {
            const bh = (d.value / max) * h;
            const cx = pad.left + band * i + band / 2;
            const x0 = cx - barW / 2;
            const y0 = pad.top + h - bh;
            const r = Math.min(4, barW / 2, bh);
            const path = bh > 0
              ? `M${x0},${pad.top + h} V${y0 + r} Q${x0},${y0} ${x0 + r},${y0} H${x0 + barW - r} Q${x0 + barW},${y0} ${x0 + barW},${y0 + r} V${pad.top + h} Z`
              : "";
            return (
              <g key={d.key} tabIndex={0} aria-label={d.tooltip ?? `${d.label}: ${d.value}`}
                 onPointerEnter={() => setActive(i)} onFocus={() => setActive(i)} onBlur={() => setActive(null)}
                 className="outline-none">
                <rect x={pad.left + band * i} y={pad.top} width={band} height={h} fill="transparent" />
                {path && <path d={path} fill={ACCENT} fillOpacity={active === null || active === i ? 1 : 0.55} />}
                {valueLabels && d.value > 0 && (
                  <text x={cx} y={y0 - 5} textAnchor="middle" fontSize={11} fontWeight={600} fill="#0f172a">{d.value}</text>
                )}
                {i % showEvery === 0 && (
                  <text x={cx} y={height - 6} textAnchor="middle" fontSize={11} fill={INK_3}>{d.label}</text>
                )}
              </g>
            );
          })}
        </svg>
      )}
      {active !== null && width > 0 && (
        <Tooltip x={pad.left + band * active + band / 2} y={pad.top + h - (data[active].value / max) * h} width={width}>
          <p className="font-semibold text-ink text-sm">{data[active].value}</p>
          <p className="text-ink-2">{data[active].tooltip ?? data[active].label}</p>
        </Tooltip>
      )}
    </div>
  );
}

/** Thin meter: share of a whole, on a lighter step of the same hue. */
export function Meter({ value, label }: { value: number | null; label: string }) {
  return (
    <div className="h-2 w-full rounded-full overflow-hidden" style={{ background: TRACK }}
         role="meter" aria-valuemin={0} aria-valuemax={100} aria-valuenow={value === null ? undefined : Math.round(value * 100)}
         aria-label={label}>
      {value !== null && value > 0 && (
        <div className="h-full rounded-full animate-grow" style={{ width: `${Math.round(value * 100)}%`, background: ACCENT }} />
      )}
    </div>
  );
}
