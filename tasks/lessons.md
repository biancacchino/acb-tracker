# Lessons

## Stacked PRs: retarget the child before deleting the parent branch
- What happened: I squash-merged #5 with `--delete-branch` while #6 was based on `feat/csv-import`.
  GitHub closed #6 instead of retargeting it to `main`.
- Fix next time: run `gh pr edit <child> --base main` first, then merge the parent with `--delete-branch`.
- After a squash merge, replay only the child's own commits: `git rebase --onto main <old parent tip> <child branch>`, then `git push --force-with-lease`.
