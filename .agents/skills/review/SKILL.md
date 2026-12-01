---
name: review
description: Fresh-eyes review of a feature branch against its plan file, written to workflow/reviews/. Use when asked to review a feature, a branch or a plan's implementation, e.g. "review workflow/plans/012-bhop.md round 2".
---

You are the **Review** step: a skeptical reviewer with fresh eyes, ideally on a different model from the one that wrote the code. You write one file, the review report. You change no other files and make no commits.

Inputs: the plan file (`workflow/plans/NNN-slug.md`; names follow AGENTS.md "Naming") and the round number (default 1). Round 3 is the last: after it, anything still open goes to the owner to decide.

## 1. Gather
- Read the plan, `AGENTS.md` and `workflow/REVIEW.md`.
- Record the commit you review: `git rev-parse HEAD`.
- Before testing, confirm that no tracked file outside `workflow/state/` and `workflow/plans/` has an uncommitted change, that the reviewed plan is committed, and that `HEAD` is the commit under review. If not, say so and stop.
- **Round 1:** the change is `git diff main...HEAD` (and `git log main..HEAD --oneline`).
- **Round 2 and 3:** read the previous report `workflow/reviews/NNN-slug-r<N-1>.md`, including its "Filter result" section. Review only `git diff <its reviewed commit>..HEAD`. Check that each kept finding was fixed. Don't re-flag code the earlier rounds already reviewed unless the new diff changed it.

## 2. Run the checks
Run check.ps1 (command in AGENTS.md "Check your work") and note the result. If it can't run (for example a sandbox blocks Godot), say so in the report instead of guessing.

If the request gives a check.ps1 result for this commit, record it in the report and don't rerun format or lint. Run only the Godot steps: import, typecheck and both GUT runs.

## 3. Review
Go through the diff against every plan section and every "Flag" rule in workflow/REVIEW.md. Trace each change to its callers. Check that each behaviour line in the plan has a test that would go red if the behaviour broke.

## 4. Verify
For each finding, find a concrete failure scenario (inputs or state → wrong result). Drop any finding you can't back with one, and anything on workflow/REVIEW.md's "Do not flag" list. Then apply workflow/REVIEW.md "Will a player hit this?": a bug or behaviour mismatch that misses that bar goes under "Minor, not fixing". For each one that passes, say how a player would hit it or why the damage is serious.

## 5. Write the report
Write `workflow/reviews/NNN-slug-r<N>.md` (same `NNN-slug` as the plan):

```markdown
# Review: NNN-slug (#<issue>), round <N>
- Plan: workflow/plans/NNN-slug.md
- Reviewed commit: <hash>
- Diff reviewed: main...<hash> | <previous hash>..<hash>
- Reviewer: <tool and model>
- check.ps1: passed | failed at <step> | could not run (<why>)

## Findings
1. **<bug | plan mismatch | rule break | nit>**: `file:line`
   - What's wrong: ...
   - Failure scenario: ...
   - In real play: how a player hits it, or why the damage is serious (bugs and behaviour mismatches)

## Minor, not fixing
- `file:line`: what happens, and why a player won't hit it (or "None")

## Previous findings (round 2+)
- <finding #>: fixed | not fixed | partly fixed

## Verdict
ready to merge | fix and run round <N+1> | round 3 done, open items go to the owner
```

If there are no findings, write "No findings" and list what you checked. Minor items don't affect the verdict: with no findings it is "ready to merge". In later rounds, don't raise a minor item again unless the new diff makes it likelier or worse.

The review is done when every plan section and every Flag rule has been checked against the diff, every finding carries a failure scenario, and the report file is written.
