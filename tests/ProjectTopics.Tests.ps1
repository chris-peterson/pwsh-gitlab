BeforeAll {
    $TestModuleName = "Projects"
    Get-Module -Name $TestModuleName -All | Remove-Module -Force -ErrorAction SilentlyContinue

    . $PSScriptRoot/../src/GitlabCli/Private/Transformations.ps1
    . $PSScriptRoot/../src/GitlabCli/Private/Validations.ps1

    Import-Module (New-Module -Name $TestModuleName -ScriptBlock ([scriptblock]::Create(
        @(
            Get-Content "$PSScriptRoot/../src/GitlabCli/Private/Transformations.ps1" -Raw
            Get-Content "$PSScriptRoot/../src/GitlabCli/Private/Validations.ps1" -Raw
            Get-Content "$PSScriptRoot/../src/GitlabCli/Private/Globals.ps1" -Raw
            Get-Content "$PSScriptRoot/../src/GitlabCli/Private/Functions/PaginationHelpers.ps1" -Raw
            Get-Content "$PSScriptRoot/../src/GitlabCli/Private/Functions/StringHelpers.ps1" -Raw
            Get-Content "$PSScriptRoot/../src/GitlabCli/Private/Functions/ObjectHelpers.ps1" -Raw
            Get-Content "$PSScriptRoot/../src/GitlabCli/Projects.psm1" -Raw
        ) -join "`n"))) -Force
}

Describe "Add-GitlabProjectTopic" {
    BeforeEach {
        Mock -CommandName Get-GitlabProject -ModuleName $TestModuleName -MockWith {
            [PSCustomObject]@{ Id = 123; PathWithNamespace = 'mygroup/myproject'; Topics = @('RFC-app-x', 'dotnetcore') }
        }
        Mock -CommandName Update-GitlabProject -ModuleName $TestModuleName -MockWith {
            [PSCustomObject]@{ Id = 123; Topics = $Topics }
        }
    }

    It "Should add a topic the project doesn't have" {
        Add-GitlabProjectTopic -ProjectId 'mygroup/myproject' -Topic 'helm'

        Should -Invoke -CommandName Update-GitlabProject -ModuleName $TestModuleName -Times 1 -Exactly -ParameterFilter {
            ($Topics -join ',') -eq 'RFC-app-x,dotnetcore,helm'
        }
    }

    It "Should not send a request for a topic that differs from an existing one only by case" {
        Add-GitlabProjectTopic -ProjectId 'mygroup/myproject' -Topic 'rfc-app-x' -WarningVariable Warnings -WarningAction SilentlyContinue

        Should -Invoke -CommandName Update-GitlabProject -ModuleName $TestModuleName -Times 0 -Exactly
        $Warnings | Should -HaveCount 1
        $Warnings[0] | Should -BeLike "*already has topic 'RFC-app-x'*Update-GitlabTopic*"
    }

    It "Should not warn for a topic the project already has with the same case" {
        Add-GitlabProjectTopic -ProjectId 'mygroup/myproject' -Topic 'dotnetcore' -WarningVariable Warnings

        Should -Invoke -CommandName Update-GitlabProject -ModuleName $TestModuleName -Times 0 -Exactly
        $Warnings | Should -HaveCount 0
    }

    It "Should add a topic requested twice in different cases only once" {
        Add-GitlabProjectTopic -ProjectId 'mygroup/myproject' -Topic 'helm', 'Helm'

        Should -Invoke -CommandName Update-GitlabProject -ModuleName $TestModuleName -Times 1 -Exactly -ParameterFilter {
            ($Topics -join ',') -eq 'RFC-app-x,dotnetcore,helm'
        }
    }

    It "Should warn when GitLab links an existing instance topic with different case" {
        Mock -CommandName Update-GitlabProject -ModuleName $TestModuleName -MockWith {
            [PSCustomObject]@{ Id = 123; Topics = @('RFC-app-x', 'dotnetcore', 'Helm') }
        }

        Add-GitlabProjectTopic -ProjectId 'mygroup/myproject' -Topic 'helm' -WarningVariable Warnings -WarningAction SilentlyContinue

        $Warnings | Should -HaveCount 1
        $Warnings[0] | Should -BeLike "*existing topic 'Helm'*in place of 'helm'*"
    }
}

Describe "Remove-GitlabProjectTopic" {
    BeforeEach {
        Mock -CommandName Get-GitlabProject -ModuleName $TestModuleName -MockWith {
            [PSCustomObject]@{ Id = 123; PathWithNamespace = 'mygroup/myproject'; Topics = @('RFC-app-x', 'dotnetcore') }
        }
        Mock -CommandName Update-GitlabProject -ModuleName $TestModuleName -MockWith {
            [PSCustomObject]@{ Id = 123; Topics = $Topics }
        }
    }

    It "Should remove a topic regardless of case" {
        Remove-GitlabProjectTopic -ProjectId 'mygroup/myproject' -Topic 'rfc-app-x' -Confirm:$false

        Should -Invoke -CommandName Update-GitlabProject -ModuleName $TestModuleName -Times 1 -Exactly -ParameterFilter {
            ($Topics -join ',') -eq 'dotnetcore'
        }
    }

    It "Should clear the topics when removing the last ones" {
        Remove-GitlabProjectTopic -ProjectId 'mygroup/myproject' -Topic 'RFC-app-x', 'dotnetcore' -Confirm:$false

        Should -Invoke -CommandName Update-GitlabProject -ModuleName $TestModuleName -Times 1 -Exactly -ParameterFilter {
            $null -ne $Topics -and $Topics.Count -eq 0
        }
    }
}
