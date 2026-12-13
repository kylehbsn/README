---
description: Find why CI is failing on this branch, fix it and push
---
The automated tests (CI) are failing on this branch.

1. Find the failing checks and read their logs (use `gh` if available).
2. Work out the root cause. Reproduce it locally if you can.
3. Fix the cause, not the symptom. Don't skip or delete tests to make them pass.
4. Run the tests locally to confirm.
5. Commit and push (no force-push).
6. Reply: outcome, cause in one line, what you changed, then a "Next:" line.
