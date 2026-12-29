# @@REPO@@

@@DESCRIPTION@@

## Workflow

1. Create a GitHub issue describing the task
2. Branch from `main`: `<type>/<issue number>-<short description>`
3. Commit in small units: `<type>(#<issue number>): <description>`
4. Open a PR against `main` that references the issue
5. Merge once CI is green

`<type>` is one of `feat`, `fix`, `refactor`, `test`, `docs`, `chore`, `ci`.
Never push directly to `main`.

## Commands

```bash
@@INSTALL@@
@@LINT@@
@@FORMAT@@
@@TYPECHECK@@
@@TEST@@
```

## Conventions

- Type annotations are required on public APIs
- New behavior comes with tests
