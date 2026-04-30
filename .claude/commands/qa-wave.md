---
description: Loop 4 Q&A defense wave orchestrator. NOT YET IMPLEMENTED — see plan section (h).
argument-hint: "<wave_num>"
---

Loop 4 (Q&A defense autoresearch loop) is not yet built in this scaffold.

The spec is recorded in `/root/.claude/plans/you-are-building-an-soft-clarke.md` section (h). To implement Loop 4:

1. Loop 2 must converge first (one philosophy's `train/pitch.md` cherry-picked to dev branch).
2. Add `.claude/agents/qa_judge.md` (hostile-question simulator).
3. Add `train/qa_defense.md` skeleton.
4. Bootstrap `proxy/current_qa.md` from a separate human-supplied passage.
5. Add QA philosophies under `program/philosophies/qa/`.
6. Replace this stub with a full orchestrator mirroring `/wave`.

Until then, this command does nothing. Output:

> ERROR: /qa-wave is not yet implemented. Loop 4 is deferred until Loop 2 converges. See plan section (h).
