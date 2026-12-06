# Git hooks

This repository versions its Git hooks in `.githooks/`:

- `commit-msg` — strips co-authoring / AI-attribution trailers from commit messages.
- `pre-push` — blocks direct pushes to `master`/`main`, enforces branch naming
  (`feature/*`; bots `dependabot/*`, `renovate/*`), and blocks outgoing commits
  with co-authoring / AI-attribution trailers.

Enable once per clone:

```sh
git config core.hooksPath .githooks
```

Bypass (discouraged): `git push --no-verify`.
