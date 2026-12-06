Review the diagnosis report of a task that ended needs-human (issue #376). The report is the evidence chain behind a machine action — verify it, then verdict.

- Every quoted line must exist where the report says it does: in the log file it names (under /task-logs when mounted, else in the issue body's excerpt of it), in the code path it cites, in the issue texts it quotes. A diagnosis built on lines nobody can find is not a diagnosis.
- The root cause must explain the ending the blocked task actually recorded — the History in the issue body — not a plausible story beside it.
- The verdict line: exactly one, the report's last line, one of the three forms. RERUN fits sound-work-or-transient faults; FILE-FIX fits a fix the report can specify fully — a base broken before the task began, or a contract-layer wall (a CI budget, workflow config) with one mechanical answer the report derives from an in-repo precedent; a contract-layer target routes `pipeline:repair files: …`. NEEDS-OWNER fits only owner-only matters: credentials, external systems, deployment choices, value choices no in-repo precedent decides, and targets under `.orchestrator/`, `.claude/`, `.mcp.json` no agent may ever write. An issue body marked 第二次诊断 must end NEEDS-OWNER.
- The diff must stay within `docs/diagnosis/`: any other change is a reject, whatever the report says.
- The report file and the final message must carry the same verdict.

VERDICT: APPROVE when the chain holds and the verdict follows from it; VERDICT: REJECT with the lines that do not hold otherwise.
