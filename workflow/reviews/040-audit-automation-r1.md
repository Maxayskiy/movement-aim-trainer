# Review: 040-audit-automation (#40), round 1

- Plan: workflow/plans/040-audit-automation.md
- Reviewed commit: c0156ceb6c8796b54d7063834795dc2202760a20
- Diff reviewed: main...c0156ceb6c8796b54d7063834795dc2202760a20
- Reviewer: Codex (GPT-6)
- check.ps1: passed in Implement at c0156ce, as supplied. Review independently ran the four Godot steps.

## Findings

1. **Plan mismatch** — `.claude/agents/auditor.md:9`. The planned empty-scope test calls `/audit` from the main checkout. In that invocation, “Never touch the caller's worktree” forbids editing the same file the auditor must append and commit. An auditor following the prohibition cannot complete the ordinary manual run or reset its count. Limit the prohibition to caller worktrees distinct from `<main>`.
2. **Bug** — `.claude/skills/implement/SKILL.md:56`. The count command targets main, but the instruction leaves the checkout for reading the newest section header unspecified. The Implement shell is still in the feature worktree. Suppose a feature branches after nine merges, another feature supplies merge ten and triggers an audit, then the first feature merges. Reading its local log supplies the old hash, so Git counts eleven and triggers a second audit after just one merge. That extra section can also displace open findings from the newest section that `/ideas` reads. Read the header and threshold from `git -C <main> show HEAD:workflow/docs/quality-log.md` after the merge check.

## Minor, not fixing

- `.claude/agents/auditor.md:20` — A file in the committed audit scope can also have a local edit in the main checkout. Reading that file by absolute path can produce a finding about unpublished code under a committed hash. This affects the audit record when someone is editing an in-scope script during the audit.

## Verification

- Verified clean tracked files, the committed plan and the requested HEAD before testing. The seven changed files match the planned scope. The diff contains no game, addon or test changes, including the real-time test list.
- Godot 4.7.2 import exited 0. Typecheck printed `TYPECHECK DONE checked=59 bad=0`. Fixed-FPS GUT passed 196/196 tests across 34 scripts. Real-time GUT passed 34/34 across three scripts. Godot emitted a root certificate store diagnostic and completed all four steps.
- Traced both callers through the branch and dirty-log guards, audit scope, earlier finding statuses, header and pattern formats, path-only commit, recommendations and merge failure handling. Checked the owner-only architecture step, roadmap cadence, quality commit scope and Ideas decision flow. The threshold appears once in the audit procedure. The diff preserves the existing audit section.
- The newest committed audit header names `0bf9640`. The plan's count command against local main returned `0`. The corresponding source diff was empty. The existing section contains no `Status: open` entries, so the Ideas startup rule calls for no prompt.
- The dirty-log and throwaway findings trials were inspected as instructions only. This review did not invoke the Claude auditor or modify main. The empty-scope audit commit and reply, this feature's merge hand-back, and the first live threshold trigger remain unverified.

## Verdict

fix and run round 2

## Filter result
| # | Verdict | Reason (one line) |
|---|---|---|
| 1 | minor | The wording at auditor.md:9 clashes with the plan's `/audit`-from-main test, but "caller's worktree" reads as a separate worktree, so the effect is small. |
| 2 | keep | implement/SKILL.md:56 doesn't say which checkout to read the newest header from; the shell is in the feature worktree, whose log can be stale. A merge after another feature's audit would count 11 and trigger a second audit. |

Kept: 1 of 2. Owner promoted finding 1 to a fix.
