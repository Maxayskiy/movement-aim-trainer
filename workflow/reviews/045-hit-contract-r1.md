# Review: 045-hit-contract (#45), round 1

- Plan: workflow/plans/045-hit-contract.md
- Reviewed commit: a44cbc7b7ed8660cff8e3f22f1a4151f47a9e690
- Diff reviewed: main...a44cbc7b7ed8660cff8e3f22f1a4151f47a9e690
- Reviewer: Codex (GPT-6)
- check.ps1: passed in Implement at the reviewed commit, confirmed by the local green record. Review independently ran the Godot steps.

## Findings

No findings.

- Traced rifle damage through the dummy to hit feedback, course scoring and debug markers. The four-shot integration test checks the ray data, damage credit and exact signal order on each physics tick, including death on the fourth shot.
- Checked parcel defaults, ignored hits, overkill, misses, walls, invalid targets, nested delivery and a receiver that queues itself for deletion. The sender accepts a Variant target so a freed instance can reach the validity check and return false, as the plan requires. The freed-receiver test exercises that call.
- Checked the player scene binding and feedback for a non-rifle source, including both sounds and marker colours, another or absent instigator, an ignored hit and an unset player. Tests that subscribe to the autoload disconnect after each case.
- Compared the test migrations with the approved list. The existing real-rifle feedback suite and real-time test list are unchanged. The diff introduces no feel values or deferred gameplay features. The two tool entry-point changes allow the required typecheck and screenshot to load scripts that reference the autoload.

## Verification

| Godot step | Review result |
| --- | --- |
| Headless import | Exit 0 |
| Typecheck | `TYPECHECK DONE checked=124 bad=0` |
| Deliberately broken script | `TYPECHECK BAD`, `checked=1 bad=1`, exit 1 |
| GUT at 128 fixed FPS | 397/397 passed, 6,107 assertions |
| GUT in real time | 34/34 passed, 168 assertions |

Godot reported a Windows root certificate store error at startup. Import, project typecheck and both GUT runs completed successfully. The existing course capture shows the F3 overlay, an X marker and 50 health above the struck dummy. [Screenshot](../../.godot/proof/045-hit-contract.png)

## Minor, not fixing

None.

## Verdict

ready to merge
