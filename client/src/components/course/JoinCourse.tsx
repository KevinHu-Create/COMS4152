import { useState, type FormEvent } from "react";
import { useNavigate } from "react-router-dom";
import { courseLabel, joinCourse, setCurrentCourseId } from "../../api";
import { Alert, AppShell, BackLink, Button, Card, Field, Input } from "../ui/ui";
import { CoursesIllustration } from "../ui/illustrations";

export function JoinCourse() {
  const navigate = useNavigate();
  const [code, setCode] = useState("");
  const [error, setError] = useState("");
  const [joining, setJoining] = useState(false);

  async function handleSubmit(e: FormEvent<HTMLFormElement>) {
    e.preventDefault();
    setError("");
    if (!code.trim()) {
      setError("Please enter the invite code from your instructor.");
      return;
    }
    setJoining(true);
    try {
      const result = await joinCourse(code.trim());
      if (result.id) {
        setCurrentCourseId(result.id);
        navigate("/events", { state: { joined: courseLabel(result) } });
      } else {
        setError(result.errors?.join(", ") || result.error || "Could not join the course.");
      }
    } catch {
      setError("Connection error. Please try again.");
    } finally {
      setJoining(false);
    }
  }

  return (
    <AppShell width="max-w-2xl">
      <BackLink />
      <Card className="overflow-hidden">
        <div className="px-6 sm:px-10 pt-8 pb-6 flex flex-col sm:flex-row items-center gap-6 border-b border-hair bg-canvas/60">
          <CoursesIllustration className="w-36 shrink-0" />
          <div className="text-center sm:text-left">
            <h1 className="text-2xl font-semibold tracking-tight">Join a Course</h1>
            <p className="text-ink-2 mt-1">Enter the 8-character invite code your instructor shared.</p>
          </div>
        </div>
        <form onSubmit={handleSubmit} className="p-6 sm:p-10 space-y-5">
          {error && <Alert>{error}</Alert>}
          <Field id="invite-code" label="Invite code" hint="Letters and numbers, for example ABCD-2345. Case does not matter.">
            <Input id="invite-code" value={code} onChange={(e) => setCode(e.target.value)} autoComplete="off"
                   placeholder="ABCD-2345" className="font-mono tracking-widest uppercase" maxLength={12} />
          </Field>
          <div className="flex justify-end gap-2">
            <Button variant="secondary" onClick={() => navigate("/events")}>Cancel</Button>
            <Button type="submit" disabled={joining}>{joining ? "Joining..." : "Join Course"}</Button>
          </div>
        </form>
      </Card>
    </AppShell>
  );
}
