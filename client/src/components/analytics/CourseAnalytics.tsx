import { useEffect, useState } from "react";
import { useNavigate, useParams } from "react-router-dom";
import { courseLabel, exportCourseCsv, getCourseAnalytics, type Course } from "../../api";
import { Alert, AppShell, Avatar, BackLink, Badge, Button, Card, EmptyState, LoadingScreen, PageHeader, StatTile } from "../ui/ui";
import { formatDate } from "../ui/format";
import { AllDoneIllustration, EmptyCalendarIllustration, LockedIllustration } from "../ui/illustrations";
import { DownloadIcon } from "../ui/icons";
import { ColumnChart, Meter, UsageCurve, type TimelinePoint } from "./charts";

interface PresentationRow {
  id: number;
  title: string;
  date: string;
  presenters: string[];
  held: boolean;
  evaluations: number;
  evaluated: number;
  eligible: number;
  participation_rate: number | null;
  average_overall: number | null;
  evaluations_closed: boolean;
}

interface Analytics {
  course: Course;
  totals: {
    students: number;
    presentations: number;
    held: number;
    evaluations: number;
    participation_rate: number | null;
    average_overall: number | null;
  };
  timeline: TimelinePoint[];
  presentations: PresentationRow[];
  score_distribution: { score: number; count: number }[];
  still_to_evaluate: { id: number; title: string; date: string; evaluations_closed: boolean; students: { id: number; name: string }[] }[];
}

function percent(rate: number | null) {
  return rate === null ? "-" : `${Math.round(rate * 100)}%`;
}

function SectionCard({ title, subtitle, action, children }: {
  title: string; subtitle?: string; action?: React.ReactNode; children: React.ReactNode;
}) {
  return (
    <Card as="section" className="p-5 sm:p-6">
      <div className="flex items-start justify-between gap-3 mb-4">
        <div>
          <h2 className="text-base font-semibold text-ink">{title}</h2>
          {subtitle && <p className="text-sm text-ink-2 mt-0.5">{subtitle}</p>}
        </div>
        {action}
      </div>
      {children}
    </Card>
  );
}

function TableToggle({ open, onToggle }: { open: boolean; onToggle: () => void }) {
  return (
    <Button variant="ghost" size="sm" onClick={onToggle} aria-expanded={open} className="whitespace-nowrap shrink-0">
      {open ? "Hide table" : "Show table"}
    </Button>
  );
}

export function CourseAnalytics() {
  const navigate = useNavigate();
  const { id } = useParams<{ id: string }>();
  const courseId = Number(id);
  const [data, setData] = useState<Analytics | null>(null);
  const [error, setError] = useState("");
  const [loading, setLoading] = useState(true);
  const [usageTable, setUsageTable] = useState(false);
  const [scoreTable, setScoreTable] = useState(false);
  const [exportNote, setExportNote] = useState("");

  useEffect(() => {
    async function load() {
      try {
        const result = await getCourseAnalytics(courseId);
        if (result.error) setError(result.error);
        else setData(result);
      } catch {
        setError("Failed to load the analytics.");
      } finally {
        setLoading(false);
      }
    }
    load();
  }, [courseId]);

  async function handleExport() {
    try {
      setExportNote(`Downloaded ${await exportCourseCsv(courseId)}.`);
    } catch (err) {
      setExportNote((err as Error).message);
    }
  }

  if (loading) return <LoadingScreen />;

  if (error || !data) {
    return (
      <AppShell width="max-w-3xl">
        <BackLink />
        <Card>
          <EmptyState illustration={<LockedIllustration />} title={error || "Course not found."}
                      action={<Button onClick={() => navigate("/events")}>Back to Events</Button>}>
            <p>Analytics are only available to the course's instructors and TAs.</p>
          </EmptyState>
        </Card>
      </AppShell>
    );
  }

  const { totals, timeline, presentations, score_distribution: scores, still_to_evaluate: owed } = data;

  return (
    <AppShell width="max-w-6xl">
      <BackLink />
      <PageHeader
        eyebrow={courseLabel(data.course)}
        title="Course Analytics"
        subtitle="How the class is using peer evaluations: activity over time, participation and scores."
        actions={
          <Button variant="secondary" size="sm" onClick={handleExport}>
            <DownloadIcon className="w-4 h-4" />
            Export CSV
          </Button>
        }
      />

      {exportNote && <Alert tone="success">{exportNote}</Alert>}

      <div className="grid grid-cols-2 lg:grid-cols-5 gap-3 mb-8 stagger">
        <StatTile elevated label="Participation" value={percent(totals.participation_rate)} max={null} />
        <StatTile elevated label="Evaluations" value={totals.evaluations} max={null} />
        <StatTile elevated label="Average overall" value={totals.average_overall} />
        <StatTile elevated label="Presentations held" value={`${totals.held} of ${totals.presentations}`} max={null} />
        <StatTile elevated label="Students" value={totals.students} max={null} />
      </div>

      <div className="grid gap-6 lg:grid-cols-3 lg:items-start mb-6">
        <div className="lg:col-span-2">
          <SectionCard title="Evaluations over time" subtitle="Running total of evaluations submitted, with each day's count below."
                       action={timeline.length > 0 && <TableToggle open={usageTable} onToggle={() => setUsageTable(!usageTable)} />}>
            {timeline.length === 0 ? (
              <EmptyState illustration={<EmptyCalendarIllustration />}>
                <p>No evaluations yet. The usage curve appears after the first one.</p>
              </EmptyState>
            ) : (
              <>
                <UsageCurve data={timeline} />
                <p className="text-xs font-medium text-ink-2 mt-4 mb-1">Evaluations per day</p>
                <ColumnChart height={110} valueLabels={false} label="Evaluations submitted each day"
                             data={timeline.map((d) => ({
                               key: d.date, value: d.count,
                               label: new Date(`${d.date}T00:00:00Z`).toLocaleDateString("en-US", { month: "short", day: "numeric", timeZone: "UTC" }),
                               tooltip: `${formatDate(d.date)}: ${d.count} ${d.count === 1 ? "evaluation" : "evaluations"}`,
                             }))} />
                {usageTable && (
                  <table className="mt-4 w-full text-sm" aria-label="Evaluations per day">
                    <thead><tr className="text-left text-xs uppercase tracking-wider text-ink-3 border-b border-hair">
                      <th className="py-2 font-medium">Date</th><th className="py-2 font-medium text-right">That day</th><th className="py-2 font-medium text-right">Total</th>
                    </tr></thead>
                    <tbody className="divide-y divide-hair tabular-nums">
                      {timeline.map((d) => (
                        <tr key={d.date}><td className="py-1.5">{formatDate(d.date)}</td><td className="py-1.5 text-right">{d.count}</td><td className="py-1.5 text-right">{d.cumulative}</td></tr>
                      ))}
                    </tbody>
                  </table>
                )}
              </>
            )}
          </SectionCard>
        </div>

        <SectionCard title="Overall scores" subtitle="How many evaluations gave each overall score."
                     action={<TableToggle open={scoreTable} onToggle={() => setScoreTable(!scoreTable)} />}>
          <ColumnChart label="Number of evaluations for each overall score from 1 to 5"
                       data={scores.map((s) => ({ key: String(s.score), label: String(s.score), value: s.count,
                                                  tooltip: `Score ${s.score}: ${s.count} ${s.count === 1 ? "evaluation" : "evaluations"}` }))} />
          {scoreTable && (
            <table className="mt-4 w-full text-sm" aria-label="Overall score counts">
              <thead><tr className="text-left text-xs uppercase tracking-wider text-ink-3 border-b border-hair">
                <th className="py-2 font-medium">Score</th><th className="py-2 font-medium text-right">Evaluations</th>
              </tr></thead>
              <tbody className="divide-y divide-hair tabular-nums">
                {scores.map((s) => <tr key={s.score}><td className="py-1.5">{s.score}</td><td className="py-1.5 text-right">{s.count}</td></tr>)}
              </tbody>
            </table>
          )}
        </SectionCard>
      </div>

      <div className="mb-6">
        <SectionCard title="Participation by presentation" subtitle="Students who evaluated each presentation, out of those who could (presenters excluded).">
          <div className="overflow-x-auto -mx-5 sm:-mx-6">
            <table className="min-w-full text-sm" aria-label="Participation by presentation">
              <thead>
                <tr className="text-left text-xs uppercase tracking-wider text-ink-3 bg-canvas border-y border-hair">
                  <th className="px-5 sm:px-6 py-2.5 font-medium">Presentation</th>
                  <th className="px-3 py-2.5 font-medium w-56">Evaluated</th>
                  <th className="px-3 py-2.5 font-medium text-right">Avg overall</th>
                  <th className="px-5 sm:px-6 py-2.5 font-medium text-right">Status</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-hair">
                {presentations.map((p) => (
                  <tr key={p.id} data-testid="participation-row">
                    <td className="px-5 sm:px-6 py-3">
                      <button type="button" onClick={() => navigate(`/admin/results/${p.id}`)} className="font-medium text-ink hover:text-accent text-left">
                        {p.title}
                      </button>
                      <p className="text-xs text-ink-3">{formatDate(p.date)}{p.presenters.length > 0 && ` · ${p.presenters.join(", ")}`}</p>
                    </td>
                    <td className="px-3 py-3">
                      <div className="flex items-center gap-3">
                        <div className="w-24 shrink-0"><Meter value={p.held ? p.participation_rate : null} label={`${p.title} participation`} /></div>
                        <span className="text-ink-2 whitespace-nowrap tabular-nums">
                          {p.held ? `${p.evaluated} of ${p.eligible} (${percent(p.participation_rate)})` : "-"}
                        </span>
                      </div>
                    </td>
                    <td className="px-3 py-3 text-right tabular-nums">{p.average_overall === null ? "-" : p.average_overall.toFixed(1)}</td>
                    <td className="px-5 sm:px-6 py-3 text-right">
                      {!p.held ? <Badge tone="gray">Upcoming</Badge> : p.evaluations_closed ? <Badge tone="gray">Closed</Badge> : <Badge tone="green">Open</Badge>}
                    </td>
                  </tr>
                ))}
                {presentations.length === 0 && (
                  <tr><td colSpan={4} className="px-6 py-8 text-center text-ink-3">No presentations yet.</td></tr>
                )}
              </tbody>
            </table>
          </div>
        </SectionCard>
      </div>

      <SectionCard title="Still to evaluate" subtitle="Students who have not yet evaluated a presentation that has happened.">
        {owed.length === 0 ? (
          <div className="flex flex-col sm:flex-row items-center gap-4 rounded-lg border border-hair bg-canvas p-5">
            <AllDoneIllustration className="w-28 shrink-0" />
            <p className="text-ink-2"><span className="block font-semibold text-ink">Everyone is up to date.</span>Every student has evaluated every presentation so far.</p>
          </div>
        ) : (
          <ul className="space-y-4" aria-label="Still to evaluate">
            {owed.map((p) => (
              <li key={p.id} data-testid="owed-row">
                <p className="text-sm font-medium text-ink">
                  {p.title} <span className="font-normal text-ink-3">· {formatDate(p.date)}{p.evaluations_closed && " · closed"}</span>
                </p>
                <ul className="mt-2 flex flex-wrap gap-2">
                  {p.students.map((s) => (
                    <li key={s.id} className="inline-flex items-center gap-1.5 rounded-full border border-hair bg-white pl-1 pr-3 py-1 text-sm">
                      <Avatar name={s.name} size="sm" />
                      {s.name}
                    </li>
                  ))}
                </ul>
              </li>
            ))}
          </ul>
        )}
      </SectionCard>
    </AppShell>
  );
}
