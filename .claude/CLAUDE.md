# tidytracks: notes for Claude

Read `dev_notes/summary.md` and `dev_notes/handover.md` first.

## Branches and releases

- Changes reach `dev` only through pull requests (a ruleset). `main` holds
  the releases, and its pull requests need one approving review
  (organisation admins can bypass it).
- Merge `dev` into `main`, and release branches into `dev`, with merge
  commits, never squashes. The squash merge of #78 made `main` and `dev`
  diverge, and `dev` into `main` then conflicted in 129 files (fixed by
  #118, Dec 2026).
- A release (as for 0.3.0, Dec 2026): a branch into `dev` with version
  x.y.z and the NEWS heading `# tidytracks x.y.z`; `dev` into `main`; a
  GitHub release `vx.y.z` on `main`, with the NEWS section as its notes;
  then `dev` to x.y.z.9000, with an empty
  `# tidytracks (development version)` section.
- `for_anonim` is `main` plus a workflow that builds packages into `bin/`,
  without `dev_notes/` (personal details). Update it by merging `main`
  into it (it cannot fast-forward), then delete `dev_notes/` again.

## Website

- pkgdown deploys from pushes to `main` and `dev`, and from releases, in a
  single concurrency group: one build runs, one waits, and a newer waiting
  build cancels the older one. To rebuild both sites, start the second
  build only once the first is running.
- With a four-part version (x.y.z.9000), `dev` builds into `dev/` on
  `gh-pages`; with a release version, it overwrites the root.
