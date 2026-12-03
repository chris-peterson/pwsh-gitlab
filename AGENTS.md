# AGENTS.md

Instructions for AI agents working on this codebase. See [CONTRIBUTING.md](CONTRIBUTING.md) for general development workflow, tooling, and code style.

## Project Layout

```text
src/GitlabCli/
  *.psm1              # Public cmdlet modules (one per domain, e.g. MergeRequests.psm1)
  Private/             # Internal helpers, validations, transformations
  GitlabCli.psd1       # Module manifest (version, exports)
tests/
  *.Tests.ps1          # Pester v5 unit tests
docs/
  <Category>/          # PlatyPS markdown docs (one folder per module)
```

## Commands

```sh
just all          # test + lint + help (what CI enforces); bare `just` only lists recipes
just check        # test + lint, no help regeneration
just help-update  # sync docs/ with cmdlet signatures (also regenerates docs/_sidebar.md)
```

Run a single test file or test by name (requires Pester v5):

```sh
pwsh -c 'Invoke-Pester ./tests/Get-GitlabTag.Tests.ps1 -Output Detailed'
pwsh -c 'Invoke-Pester ./tests -FullNameFilter "*Get-GitlabTag*"'
```

`just test` excludes tests tagged `Online` (they hit the network, e.g. `ApiDocLinks.Tests.ps1`).

## Architecture

- **Loading** — `GitlabCli.psd1` loads every `Private/` file via `ScriptsToProcess` (so they run in the caller's scope and every nested module can see them), then each public `*.psm1` via `NestedModules`. A new private file or public module must be added to those lists, and every new public cmdlet/alias to `FunctionsToExport`/`AliasesToExport`.
- **Request flow** — a typical cmdlet resolves its target (`Resolve-GitlabProjectId`/`Resolve-GitlabGroupId`, where `'.'` means "infer from the current git checkout"), calls `Invoke-GitlabApi` (in `Utilities.psm1`), and pipes the result to `New-GitlabObject '<DisplayType>'`.
- **Site resolution** — `Resolve-GitlabSite` picks the GitLab instance from `-SiteUrl`, else any `SiteUrl` bound further up the call stack, else the local git remote, else the default site in `~/.config/powershell/gitlabcli/config.yml` (or `GITLAB_URL`/`GITLAB_ACCESS_TOKEN`).
- **Output objects** — `New-GitlabObject` PascalCases API fields, adds `Url` and `<Type>Id` aliases (from `Iid` unless overridden in `$global:GitlabIdentityPropertyNameExemptions`), and tags the object with the `Gitlab.*` type name. Table views and script properties for that type live in `Formats.ps1xml` / `Types.ps1xml`; `tests/FormatAndTypeData.Tests.ps1` guards that they load.
- **Docs site** — `docs/` is a docsify site. `just help-update` creates stubs for new cmdlets and rebuilds the sidebar; fill in descriptions in the generated `docs/<Category>/<Cmdlet>.md` and the category `README.md` table.

## Things to Know

- **Link the REST docs above every `Invoke-GitlabApi` call** — a blank line, then a `# https://docs.gitlab.com/...` comment directly above the call (see `rules/document-api-calls.md`).
- **Release notes** — add a line under `## [Unreleased]` in `CHANGELOG.md` for user-visible changes; the release job promotes it into the manifest and changelog. Don't bump `ModuleVersion` by hand.

- **Documentation lives in `docs/`** — do not add comment-based help (`<# .SYNOPSIS #>`) to public cmdlets in `*.psm1` files. Edit `docs/<Category>/<Cmdlet>.md` directly. Private helpers in `Private/` _may_ use comment-based help.
- **`$SiteUrl` looks unused but isn't** — it is read from the call stack by `Resolve-GitlabSite`. Do not remove it from function signatures.
- **Test mocking pattern** — mock `Invoke-GitlabApi`, `New-GitlabObject`, and resolver functions. Private helpers needed by the module under test (e.g. `Globals.ps1`, `PaginationHelpers.ps1`) must be included _inside_ the `New-Module` scriptblock, not dot-sourced outside it — modules only see their own scope and global. **Exception:** `Transformations.ps1` (which defines PowerShell classes used as parameter attributes like `[GitlabDate()]`) must be dot-sourced _outside_ the `New-Module` scriptblock — classes must be registered in the type system before `[scriptblock]::Create()` parses function signatures that reference them. See `tests/Get-GitlabMergeRequest.Tests.ps1` for the pattern. When a function under test calls another module function that uses one of those attributes, or a test mocks such a function, include `Transformations.ps1` _inside_ the scriptblock as well; see `tests/Members.Tests.ps1`.
- **Asserting on what a user sees** — `"What if:"` lines bypass every output stream, so redirection can't capture them. `Get-DisplayedText` in `tests/TestHelpers.ps1` records a transcript; see `tests/Variables.Tests.ps1`.
- **Run `just all` before finishing** — it runs tests, lint, and help-update in one shot. CI enforces all three.

## Coding Style

The style has evolved over time

An example, older-style code used hashtable indexing (e.g. `$Foo['bar']`).  We prefer the cleaner `$Foo.bar`; but don't mix and match
or increase scope -- instead -- match the "ambient" style
