# https://just.systems/man/en/

# What this is, and every recipe there is
[private]
default:
    @echo ""
    @echo "  GitlabCli: a PowerShell module for the GitLab API"
    @echo ""
    @echo "  Before you push:   just all     tests, lint, and docs, same gates as CI"
    @echo ""
    @just --list --unsorted --list-heading '' --list-prefix '    '
    @echo ""
    @echo "  Recipes run in pwsh 7.1+; see CONTRIBUTING.md for setup."
    @echo ""

# Everything CI checks: tests, lint, then regenerate docs and help
[group('before you push')]
all: test lint help

# Tests and lint, without touching the tree
[group('before you push')]
check: test lint

# Pester unit tests (skips tests tagged Online)
[group('before you push')]
test:
    #!/usr/bin/env pwsh
    Import-Module Pester
    $Config = New-PesterConfiguration
    $Config.Run.Exit = $true
    $Config.Filter.ExcludeTag = 'Online'
    Invoke-Pester -Configuration $Config

# PSScriptAnalyzer over src/ and build/
[group('before you push')]
lint:
    #!/usr/bin/env pwsh
    $Results = './src', './build' | Invoke-ScriptAnalyzer -Recurse -Settings ./PSScriptAnalyzerSettings.ps1
    if ($Results) { $Results | Format-Table -AutoSize; exit 1 } else { Write-Host "No linting issues found." }

# Regenerate cmdlet docs, then rebuild the module's help XML
[group('docs')]
help: help-update help-export

# Sync docs/ with cmdlet signatures; stubs new cmdlets, rebuilds the sidebar
[group('docs')]
help-update:
    pwsh -File ./docs/.support/scripts/Update-Help.ps1

# Build Get-Help XML from docs/ into src/GitlabCli/en-US (gitignored)
[group('docs')]
help-export:
    pwsh -File ./docs/.support/scripts/Export-Help.ps1

# Serve the docs site locally and open it (needs docsify)
[group('docs')]
docs:
    docsify serve ./docs -o
