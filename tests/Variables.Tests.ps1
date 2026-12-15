BeforeAll {
  . $PSScriptRoot/../src/GitlabCli/Private/Transformations.ps1
  . $PSScriptRoot/TestHelpers.ps1

  foreach ($Name in 'Projects', 'Groups') {
    Get-Module -Name $Name -All | Remove-Module -Force -ErrorAction SilentlyContinue
    Import-Module (New-Module -Name $Name -ScriptBlock ([scriptblock]::Create(
      @(
        Get-Content "$PSScriptRoot/../src/GitlabCli/Private/Globals.ps1" -Raw
        Get-Content "$PSScriptRoot/../src/GitlabCli/Private/Functions/ApiHelpers.ps1" -Raw
        Get-Content "$PSScriptRoot/../src/GitlabCli/Private/Functions/SensitiveValueHelpers.ps1" -Raw
        Get-Content "$PSScriptRoot/../src/GitlabCli/Private/Functions/PaginationHelpers.ps1" -Raw
        Get-Content "$PSScriptRoot/../src/GitlabCli/Private/Functions/StringHelpers.ps1" -Raw
        Get-Content "$PSScriptRoot/../src/GitlabCli/$Name.psm1" -Raw
      ) -join "`n"))) -Force
  }

  function global:Invoke-GitlabApi {
    param(
      [Parameter(Position=0)][Alias('Method')][string]$HttpMethod,
      [Parameter(Position=1)][string]$Path,
      [hashtable]$Query,
      [hashtable]$Body,
      [uint]$MaxPages
    )
  }
  function global:Resolve-GitlabProjectId { param([string]$ProjectId) 42 }
  function global:Resolve-GitlabGroupId { param([string]$GroupId) 18 }
  function global:New-GitlabObject {
    param(
      [Parameter(ValueFromPipeline)]$InputObject,
      [Parameter(Position=0)][string]$DisplayType
    )
    process { $InputObject }
  }
}

Describe "Get-GitlabProjectVariable" {
  It "Should write a non-terminating not-found error for a missing key" {
    Mock -CommandName Invoke-GitlabApi -ModuleName Projects -MockWith { throw (New-HttpError 404) }
    $Result = Get-GitlabProjectVariable -ProjectId 'g/p' -Key 'MISSING' -ErrorAction SilentlyContinue -ErrorVariable Errors
    $Result | Should -BeNullOrEmpty
    $Errors.CategoryInfo.Category | Should -Contain 'ObjectNotFound'
  }

  It "Should still throw for other failures" {
    Mock -CommandName Invoke-GitlabApi -ModuleName Projects -MockWith { throw (New-HttpError 500) }
    { Get-GitlabProjectVariable -ProjectId 'g/p' -Key 'K' -ErrorAction SilentlyContinue } | Should -Throw
  }

  It "Should name one variable with -EnvironmentScope" {
    Mock -CommandName Invoke-GitlabApi -ModuleName Projects -MockWith { [PSCustomObject]@{ Key = 'K'; EnvironmentScope = 'production' } }
    Get-GitlabProjectVariable -ProjectId 'g/p' -Key 'K' -EnvironmentScope 'production' | Out-Null
    Should -Invoke Invoke-GitlabApi -ModuleName Projects -ParameterFilter { $Path -eq 'projects/42/variables/K' -and $Query['filter[environment_scope]'] -eq 'production' }
  }

  It "Should list only the variables in -EnvironmentScope" {
    Mock -CommandName Invoke-GitlabApi -ModuleName Projects -MockWith {
      [PSCustomObject]@{ Key = 'K'; EnvironmentScope = 'production' }
      [PSCustomObject]@{ Key = 'K'; EnvironmentScope = 'staging' }
      [PSCustomObject]@{ Key = 'J'; EnvironmentScope = '*' }
    }
    $Result = @(Get-GitlabProjectVariable -ProjectId 'g/p' -EnvironmentScope 'staging')
    $Result.Count | Should -Be 1
    $Result[0].EnvironmentScope | Should -Be 'staging'
  }
}

Describe "Set-GitlabProjectVariable" {
  BeforeEach {
    Mock -CommandName Get-GitlabProject -ModuleName Projects -MockWith {
      [PSCustomObject]@{ Id = $ProjectId; PathWithNamespace = "group/$ProjectId" }
    }
    Mock -CommandName Invoke-GitlabApi -ModuleName Projects -ParameterFilter { $HttpMethod -eq 'GET' } -MockWith { throw (New-HttpError 404) }
    Mock -CommandName Invoke-GitlabApi -ModuleName Projects -ParameterFilter { $HttpMethod -ne 'GET' } -MockWith { [PSCustomObject]@{ key = 'K' } }
  }

  It "Should create a variable that doesn't exist" {
    Set-GitlabProjectVariable -ProjectId 1 'K' 'SECRET-VALUE' | Out-Null
    Should -Invoke Invoke-GitlabApi -ModuleName Projects -ParameterFilter { $HttpMethod -eq 'POST' -and $Path -eq 'projects/1/variables' }
  }

  It "Should update a variable that exists" {
    Mock -CommandName Invoke-GitlabApi -ModuleName Projects -ParameterFilter { $HttpMethod -eq 'GET' } -MockWith { [PSCustomObject]@{ key = 'K' } }
    Set-GitlabProjectVariable -ProjectId 1 'K' 'SECRET-VALUE' | Out-Null
    Should -Invoke Invoke-GitlabApi -ModuleName Projects -ParameterFilter { $HttpMethod -eq 'PUT' -and $Path -eq 'projects/1/variables/K' }
  }

  It "Should not treat a failed lookup as a missing variable" {
    Mock -CommandName Invoke-GitlabApi -ModuleName Projects -ParameterFilter { $HttpMethod -eq 'GET' } -MockWith { throw (New-HttpError 500) }
    { Set-GitlabProjectVariable -ProjectId 1 'K' 'SECRET-VALUE' } | Should -Throw
    Should -Invoke Invoke-GitlabApi -ModuleName Projects -ParameterFilter { $HttpMethod -ne 'GET' } -Times 0
  }

  It "Should set the variable on every project from the pipeline" {
    @(
      [PSCustomObject]@{ PSTypeName = 'Gitlab.Project'; ProjectId = 1 }
      [PSCustomObject]@{ PSTypeName = 'Gitlab.Project'; ProjectId = 2 }
    ) | Set-GitlabProjectVariable 'K' 'SECRET-VALUE' -Protect $true -Mask $true -NoExpand | Out-Null
    Should -Invoke Invoke-GitlabApi -ModuleName Projects -ParameterFilter { $HttpMethod -eq 'POST' -and $Path -eq 'projects/1/variables' -and $Body.masked -and $Body.raw }
    Should -Invoke Invoke-GitlabApi -ModuleName Projects -ParameterFilter { $HttpMethod -eq 'POST' -and $Path -eq 'projects/2/variables' }
  }

  It "Should report the change under -WhatIf without printing the value" {
    $Text = Get-DisplayedText { Set-GitlabProjectVariable -ProjectId 1 'DEPLOY_TOKEN' 'SECRET-VALUE' -WhatIf }
    $Text | Should -Match 'What if'
    $Text | Should -Not -Match 'SECRET-VALUE'
    Should -Invoke Invoke-GitlabApi -ModuleName Projects -ParameterFilter { $HttpMethod -ne 'GET' } -Times 0
  }

  It "Should accept an empty value only under -WhatIf" {
    { Set-GitlabProjectVariable -ProjectId 1 'K' $null -WhatIf } | Should -Not -Throw
    { Set-GitlabProjectVariable -ProjectId 1 'K' '' } | Should -Throw '*empty*'
    Should -Invoke Invoke-GitlabApi -ModuleName Projects -ParameterFilter { $HttpMethod -ne 'GET' } -Times 0
  }

  It "Should create a hidden variable with -Hidden" {
    Set-GitlabProjectVariable -ProjectId 1 'K' 'SECRET-VALUE' -Hidden | Out-Null
    Should -Invoke Invoke-GitlabApi -ModuleName Projects -ParameterFilter { $HttpMethod -eq 'POST' -and $Body.masked_and_hidden -and $Body.masked }
  }

  It "Should refuse -Hidden with -Mask false" {
    { Set-GitlabProjectVariable -ProjectId 1 'K' 'SECRET-VALUE' -Hidden -Mask $false } | Should -Throw '*masked*'
    Should -Invoke Invoke-GitlabApi -ModuleName Projects -Times 0
  }

  It "Should update a hidden variable's value and keep it hidden" {
    Mock -CommandName Invoke-GitlabApi -ModuleName Projects -ParameterFilter { $HttpMethod -eq 'GET' } -MockWith { [PSCustomObject]@{ Key = 'K'; Masked = $true; Hidden = $true } }
    Set-GitlabProjectVariable -ProjectId 1 'K' 'NEW-VALUE' | Out-Null
    Should -Invoke Invoke-GitlabApi -ModuleName Projects -ParameterFilter { $HttpMethod -eq 'PUT' -and $Body.value -eq 'NEW-VALUE' -and $Body.masked -and -not $Body.ContainsKey('masked_and_hidden') }
    Should -Invoke Invoke-GitlabApi -ModuleName Projects -ParameterFilter { $HttpMethod -in 'DELETE', 'POST' } -Times 0
  }

  It "Should update a hidden variable in place when -Hidden matches" {
    Mock -CommandName Invoke-GitlabApi -ModuleName Projects -ParameterFilter { $HttpMethod -eq 'GET' } -MockWith { [PSCustomObject]@{ Key = 'K'; Masked = $true; Hidden = $true } }
    Set-GitlabProjectVariable -ProjectId 1 'K' 'NEW-VALUE' -Hidden | Out-Null
    Should -Invoke Invoke-GitlabApi -ModuleName Projects -ParameterFilter { $HttpMethod -eq 'PUT' }
    Should -Invoke Invoke-GitlabApi -ModuleName Projects -ParameterFilter { $HttpMethod -in 'DELETE', 'POST' } -Times 0
  }

  It "Should recreate a visible variable as hidden, keeping its other settings" {
    Mock -CommandName Invoke-GitlabApi -ModuleName Projects -ParameterFilter { $HttpMethod -eq 'GET' } -MockWith {
      [PSCustomObject]@{ Key = 'K'; Masked = $false; Hidden = $false; Protected = $true; Description = 'deploy'; VariableType = 'file'; EnvironmentScope = 'production' }
    }
    Set-GitlabProjectVariable -ProjectId 1 'K' 'NEW-VALUE' -Hidden -EnvironmentScope 'production' | Out-Null
    Should -Invoke Invoke-GitlabApi -ModuleName Projects -ParameterFilter { $HttpMethod -eq 'DELETE' -and $Path -eq 'projects/1/variables/K' -and $Query['filter[environment_scope]'] -eq 'production' } -Times 1
    Should -Invoke Invoke-GitlabApi -ModuleName Projects -ParameterFilter {
      $HttpMethod -eq 'POST' -and $Body.masked_and_hidden -and $Body.masked -and $Body.protected -and
      $Body.description -eq 'deploy' -and $Body.variable_type -eq 'file' -and $Body.environment_scope -eq 'production'
    } -Times 1
    Should -Invoke Invoke-GitlabApi -ModuleName Projects -ParameterFilter { $HttpMethod -eq 'PUT' } -Times 0
  }

  It "Should recreate a hidden variable as visible with -Hidden:`$false" {
    Mock -CommandName Invoke-GitlabApi -ModuleName Projects -ParameterFilter { $HttpMethod -eq 'GET' } -MockWith { [PSCustomObject]@{ Key = 'K'; Masked = $true; Hidden = $true } }
    Set-GitlabProjectVariable -ProjectId 1 'K' 'NEW-VALUE' -Hidden:$false | Out-Null
    Should -Invoke Invoke-GitlabApi -ModuleName Projects -ParameterFilter { $HttpMethod -eq 'DELETE' } -Times 1
    Should -Invoke Invoke-GitlabApi -ModuleName Projects -ParameterFilter { $HttpMethod -eq 'POST' -and -not $Body.ContainsKey('masked_and_hidden') -and $Body.masked } -Times 1
  }

  It "Should say the variable is gone when recreating it fails after the delete" {
    Mock -CommandName Invoke-GitlabApi -ModuleName Projects -ParameterFilter { $HttpMethod -eq 'GET' } -MockWith { [PSCustomObject]@{ Key = 'K'; Hidden = $false } }
    Mock -CommandName Invoke-GitlabApi -ModuleName Projects -ParameterFilter { $HttpMethod -eq 'POST' } -MockWith { throw 'boom' }
    { Set-GitlabProjectVariable -ProjectId 1 'K' 'NEW-VALUE' -Hidden } | Should -Throw "*'K'*no longer exists*boom*"
  }

  It "Should neither delete nor create when recreating under -WhatIf, and not print the value" {
    Mock -CommandName Invoke-GitlabApi -ModuleName Projects -ParameterFilter { $HttpMethod -eq 'GET' } -MockWith { [PSCustomObject]@{ Key = 'K'; Hidden = $false } }
    $Text = Get-DisplayedText { Set-GitlabProjectVariable -ProjectId 1 'K' 'SECRET-VALUE' -Hidden -WhatIf -Verbose }
    $Text | Should -Match 'recreate'
    $Text | Should -Not -Match 'SECRET-VALUE'
    Should -Invoke Invoke-GitlabApi -ModuleName Projects -ParameterFilter { $HttpMethod -ne 'GET' } -Times 0
  }

  It "Should not print a hidden variable's value under -WhatIf, whatever its key" {
    $Text = Get-DisplayedText { Set-GitlabProjectVariable -ProjectId 1 'PLAIN_NAME' 'SECRET-VALUE' -Hidden -WhatIf -Verbose }
    $Text | Should -Match 'What if'
    $Text | Should -Not -Match 'SECRET-VALUE'
  }

  It "Should create the variable in -EnvironmentScope" {
    Set-GitlabProjectVariable -ProjectId 1 'K' 'V' -EnvironmentScope 'staging' | Out-Null
    Should -Invoke Invoke-GitlabApi -ModuleName Projects -ParameterFilter { $HttpMethod -eq 'GET' -and $Query['filter[environment_scope]'] -eq 'staging' }
    Should -Invoke Invoke-GitlabApi -ModuleName Projects -ParameterFilter { $HttpMethod -eq 'POST' -and $Body.environment_scope -eq 'staging' }
  }

  It "Should update only the variable in -EnvironmentScope" {
    Mock -CommandName Invoke-GitlabApi -ModuleName Projects -ParameterFilter { $HttpMethod -eq 'GET' } -MockWith { [PSCustomObject]@{ Key = 'K'; EnvironmentScope = 'staging' } }
    Set-GitlabProjectVariable -ProjectId 1 'K' 'V' -EnvironmentScope 'staging' | Out-Null
    Should -Invoke Invoke-GitlabApi -ModuleName Projects -ParameterFilter { $HttpMethod -eq 'PUT' -and $Query['filter[environment_scope]'] -eq 'staging' -and -not $Body.ContainsKey('environment_scope') }
  }

  It "Should set the description with -Description" {
    Set-GitlabProjectVariable -ProjectId 1 'K' 'V' -Description 'Deploy token' | Out-Null
    Should -Invoke Invoke-GitlabApi -ModuleName Projects -ParameterFilter { $HttpMethod -eq 'POST' -and $Body.description -eq 'Deploy token' }
  }
}

Describe "Remove-GitlabProjectVariable" {
  BeforeEach {
    Mock -CommandName Get-GitlabProject -ModuleName Projects -MockWith { [PSCustomObject]@{ Id = 1; PathWithNamespace = 'group/p' } }
    Mock -CommandName Invoke-GitlabApi -ModuleName Projects -MockWith {}
  }

  It "Should delete only the variable in -EnvironmentScope" {
    Remove-GitlabProjectVariable -ProjectId 1 'K' -EnvironmentScope 'production' -Confirm:$false
    Should -Invoke Invoke-GitlabApi -ModuleName Projects -ParameterFilter { $HttpMethod -eq 'DELETE' -and $Path -eq 'projects/1/variables/K' -and $Query['filter[environment_scope]'] -eq 'production' } -Times 1
  }
}

Describe "Get-GitlabGroupVariable" {
  It "Should write a non-terminating not-found error for a missing key" {
    Mock -CommandName Invoke-GitlabApi -ModuleName Groups -MockWith { throw (New-HttpError 404) }
    $Result = Get-GitlabGroupVariable -GroupId 'g' -Key 'MISSING' -ErrorAction SilentlyContinue -ErrorVariable Errors
    $Result | Should -BeNullOrEmpty
    $Errors.CategoryInfo.Category | Should -Contain 'ObjectNotFound'
  }
}

Describe "Set-GitlabGroupVariable" {
  It "Should report the change under -WhatIf without printing the value" {
    Mock -CommandName Invoke-GitlabApi -ModuleName Groups -ParameterFilter { $HttpMethod -eq 'GET' } -MockWith { throw (New-HttpError 404) }
    Mock -CommandName Invoke-GitlabApi -ModuleName Groups -ParameterFilter { $HttpMethod -ne 'GET' } -MockWith {}
    $Text = Get-DisplayedText { Set-GitlabGroupVariable -GroupId 'g' 'DEPLOY_TOKEN' 'SECRET-VALUE' -WhatIf }
    $Text | Should -Match 'What if'
    $Text | Should -Not -Match 'SECRET-VALUE'
    Should -Invoke Invoke-GitlabApi -ModuleName Groups -ParameterFilter { $HttpMethod -ne 'GET' } -Times 0
  }

  It "Should create a hidden variable in -EnvironmentScope" {
    Mock -CommandName Invoke-GitlabApi -ModuleName Groups -ParameterFilter { $HttpMethod -eq 'GET' } -MockWith { throw (New-HttpError 404) }
    Mock -CommandName Invoke-GitlabApi -ModuleName Groups -ParameterFilter { $HttpMethod -ne 'GET' } -MockWith {}
    Set-GitlabGroupVariable -GroupId 'g' 'K' 'V' -Hidden -EnvironmentScope 'production' -Description 'Deploy token' | Out-Null
    Should -Invoke Invoke-GitlabApi -ModuleName Groups -ParameterFilter { $HttpMethod -eq 'GET' -and $Query['filter[environment_scope]'] -eq 'production' }
    Should -Invoke Invoke-GitlabApi -ModuleName Groups -ParameterFilter {
      $HttpMethod -eq 'POST' -and $Path -eq 'groups/18/variables' -and $Body.masked_and_hidden -and $Body.environment_scope -eq 'production' -and $Body.description -eq 'Deploy token'
    }
  }

  It "Should update a hidden variable's value and keep it hidden" {
    Mock -CommandName Invoke-GitlabApi -ModuleName Groups -ParameterFilter { $HttpMethod -eq 'GET' } -MockWith { [PSCustomObject]@{ Key = 'K'; Masked = $true; Hidden = $true } }
    Mock -CommandName Invoke-GitlabApi -ModuleName Groups -ParameterFilter { $HttpMethod -ne 'GET' } -MockWith {}
    Set-GitlabGroupVariable -GroupId 'g' 'K' 'NEW-VALUE' | Out-Null
    Should -Invoke Invoke-GitlabApi -ModuleName Groups -ParameterFilter { $HttpMethod -eq 'PUT' -and $Body.masked }
    Should -Invoke Invoke-GitlabApi -ModuleName Groups -ParameterFilter { $HttpMethod -in 'DELETE', 'POST' } -Times 0
  }

  It "Should recreate a visible variable as hidden" {
    Mock -CommandName Invoke-GitlabApi -ModuleName Groups -ParameterFilter { $HttpMethod -eq 'GET' } -MockWith { [PSCustomObject]@{ Key = 'K'; Hidden = $false; Protected = $true } }
    Mock -CommandName Invoke-GitlabApi -ModuleName Groups -ParameterFilter { $HttpMethod -ne 'GET' } -MockWith {}
    Set-GitlabGroupVariable -GroupId 'g' 'K' 'NEW-VALUE' -Hidden | Out-Null
    Should -Invoke Invoke-GitlabApi -ModuleName Groups -ParameterFilter { $HttpMethod -eq 'DELETE' -and $Path -eq 'groups/18/variables/K' } -Times 1
    Should -Invoke Invoke-GitlabApi -ModuleName Groups -ParameterFilter { $HttpMethod -eq 'POST' -and $Body.masked_and_hidden -and $Body.protected } -Times 1
  }

  It "Should say the variable is gone when recreating it fails after the delete" {
    Mock -CommandName Invoke-GitlabApi -ModuleName Groups -ParameterFilter { $HttpMethod -eq 'GET' } -MockWith { [PSCustomObject]@{ Key = 'K'; Hidden = $false } }
    Mock -CommandName Invoke-GitlabApi -ModuleName Groups -ParameterFilter { $HttpMethod -eq 'DELETE' } -MockWith {}
    Mock -CommandName Invoke-GitlabApi -ModuleName Groups -ParameterFilter { $HttpMethod -eq 'POST' } -MockWith { throw 'boom' }
    { Set-GitlabGroupVariable -GroupId 'g' 'K' 'NEW-VALUE' -Hidden } | Should -Throw "*'K'*no longer exists*boom*"
  }
}

Describe "Remove-GitlabGroupVariable" {
  It "Should delete only the variable in -EnvironmentScope" {
    Mock -CommandName Invoke-GitlabApi -ModuleName Groups -MockWith {}
    Mock -CommandName Write-Host -ModuleName Groups -MockWith {}
    Remove-GitlabGroupVariable -GroupId 'g' 'K' -EnvironmentScope 'production' -Confirm:$false
    Should -Invoke Invoke-GitlabApi -ModuleName Groups -ParameterFilter { $HttpMethod -eq 'DELETE' -and $Path -eq 'groups/18/variables/K' -and $Query['filter[environment_scope]'] -eq 'production' } -Times 1
  }
}
