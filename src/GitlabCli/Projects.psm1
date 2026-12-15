function Get-GitlabProject {

    [CmdletBinding(DefaultParameterSetName='ById')]
    [OutputType('Gitlab.Project')]
    param (
        [Parameter(Position=0, ParameterSetName='ById', ValueFromPipelineByPropertyName)]
        [string]
        $ProjectId = '.',

        [Parameter(Position=0, Mandatory, ParameterSetName='ByGroup', ValueFromPipelineByPropertyName)]
        [string]
        $GroupId,

        [Parameter(ParameterSetName='ByUser')]
        [string]
        $UserId,

        [Parameter(ParameterSetName='ByUser')]
        [switch]
        $Mine,

        [Parameter(Position=0, Mandatory, ParameterSetName='ByTopics')]
        [string []]
        $Topics,

        [Parameter()]
        [string]
        $Search,

        [Parameter(ParameterSetName='ByGroup')]
        [Alias('r')]
        [switch]
        $Recurse,

        [Parameter(Position=0, Mandatory, ParameterSetName='ByUrl')]
        [string]
        $Url,

        [Parameter()]
        [string]
        $Select,

        [switch]
        [Parameter(ParameterSetName='ByGroup')]
        $IncludeArchived = $false,

        [Parameter()]
        [uint]
        $MaxPages,

        [switch]
        [Parameter()]
        $All,

        [Parameter()]
        [string]
        $SiteUrl
    )

    $ProjectId = $ProjectId.TrimEnd('/')

    $MaxPages = Resolve-GitlabMaxPages -MaxPages:$MaxPages -All:$All -Recurse:$Recurse
    $Projects = @()
    switch ($PSCmdlet.ParameterSetName) {
        ById {
            if ($Search) {
                # https://docs.gitlab.com/api/projects/#list-all-projects
                $Projects = Invoke-GitlabApi GET "projects" -Query @{
                    search = $Search
                } -MaxPages $MaxPages
            } else {
                if ($ProjectId -eq '.') {
                    $ProjectId = $(Get-LocalGitContext).Project
                    if (-not $ProjectId) {
                        throw "Could not infer project based on current directory ($(Get-Location))"
                    }
                }
                # https://docs.gitlab.com/api/projects/#get-a-single-project
                $Projects = Invoke-GitlabApi GET "projects/$($ProjectId | ConvertTo-UrlEncoded)"
            }
        }
        ByGroup {
            $Group = Get-GitlabGroup $GroupId
            $Query = @{
                'include_subgroups' = $Recurse ? 'true' : 'false'
            }

            if($Search) {
                $Query['search'] = $Search
            }

            if (-not $IncludeArchived) {
                $Query['archived'] = 'false'
            }
            # https://docs.gitlab.com/api/groups/#list-a-groups-projects
            $Projects = Invoke-GitlabApi GET "groups/$($Group.Id)/projects" $Query -MaxPages $MaxPages |
                Where-Object { $($_.path_with_namespace).StartsWith($Group.FullPath) } |
                Sort-Object -Property 'Name'
        }
        ByUser {
            if ($Mine) {
                if ($UserId) {
                    Write-Warning "Ignoring '-UserId $UserId' parameter since -Mine was also provided"
                }
                $UserId = Get-GitlabUser -Me | Select-Object -ExpandProperty Username
            }
            $Query = @{}
            if ($Search) {
                $Query.search = $Search
            }
            # https://docs.gitlab.com/api/projects/#list-user-projects
            $Projects = Invoke-GitlabApi GET "users/$UserId/projects" -Query $Query -MaxPages $MaxPages
        }
        ByTopics {
            $Query = @{
                topic = $Topics -join ','
            }
            if ($Search) {
                $Query.search = $Search
            }
            # https://docs.gitlab.com/api/projects/#list-all-projects
            $Projects = Invoke-GitlabApi GET "projects" -Query $Query -MaxPages $MaxPages
        }
        ByUrl {
            $Match = $Url | Get-GitlabResourceFromUrl
            if ($Match) {
                Get-GitlabProject -ProjectId $Match.ProjectId
            } else {
                throw "Url didn't match expected format"
            }
        }
    }

    $Projects |
        New-GitlabObject 'Gitlab.Project' |
        Save-ProjectToCache |
        Get-FilteredObject $Select
}

function ConvertTo-GitlabTriggerYaml {
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory, ValueFromPipeline)]
        $InputObject,

        [Parameter()]
        [ValidateSet('depend')]
        [string]
        $Strategy,

        [Parameter()]
        [string]
        $StageName = 'trigger'
    )
    Begin {
        $Yaml = @"
stages:
  - $StageName
"@
        $Projects = @()
        if ([string]::IsNullOrWhiteSpace($Strategy)) {
            $StrategyYaml = ''
        } else {
            $StrategyYaml = "`n    strategy: $Strategy"
        }
    }
    Process {
        foreach ($Object in $InputObject) {
            if ($Projects.Contains($Object.ProjectId)) {
                continue
            }
            $Projects += $Object.ProjectId
            $Yaml += @"


$($Object.Name):
  stage: $StageName
  trigger:
    project: $($Object.PathWithNamespace)$StrategyYaml
"@
        }
    }
    End {
        $Yaml
    }
}

function Move-GitlabProject {
    [Alias("Transfer-GitlabProject")]
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType('Gitlab.Project')]
    param (
        [Parameter(ValueFromPipelineByPropertyName)]
        [string]
        $ProjectId = '.',

        [Parameter(Mandatory)]
        [string]
        $DestinationGroup,

        [Parameter()]
        [string]
        $SiteUrl
    )

    $SourceProject = Get-GitlabProject -ProjectId $ProjectId
    $Group = Get-GitlabGroup -GroupId $DestinationGroup

    if ($PSCmdlet.ShouldProcess("group $($Group.FullPath)", "transfer '$($SourceProject.PathWithNamespace)'")) {
        # https://docs.gitlab.com/ee/api/projects.html#transfer-a-project-to-a-new-namespace
        Invoke-GitlabApi PUT "projects/$($SourceProject.Id)/transfer" @{
            namespace = $Group.Id
        } | New-GitlabObject 'Gitlab.Project'
    }
}

function Rename-GitlabProject {
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType('Gitlab.Project')]
    param (
        [Parameter(Mandatory=$false, ValueFromPipelineByPropertyName=$true)]
        [string]
        $ProjectId = '.',

        [Parameter(Position=0, Mandatory=$true)]
        [string]
        $NewName,

        [Parameter(Mandatory=$false)]
        [string]
        $SiteUrl
    )

    if ($PSCmdlet.ShouldProcess("$ProjectId", "rename to '$NewName'")) {
        Update-GitlabProject -ProjectId $ProjectId -Name $NewName -Path $NewName
    }
}

# https://docs.gitlab.com/ee/api/projects.html#fork-project
function Copy-GitlabProject {
    [Alias("Fork-GitlabProject")]
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([PSCustomObject])]
    param (
        [Parameter(Mandatory=$false)]
        [string]
        $ProjectId = '.',

        [Parameter(Position=0, Mandatory=$true)]
        [string]
        $DestinationGroup,

        [Parameter(Mandatory=$false)]
        [string]
        $DestinationProjectName,


        # https://docs.gitlab.com/ee/api/projects.html#delete-an-existing-forked-from-relationship
        [TrueOrFalse()][bool]
        [Parameter(Mandatory=$false)]
        $PreserveForkRelationship = $true,

        [Parameter(Mandatory=$false)]
        [string]
        $SiteUrl
    )

    $SourceProject = Get-GitlabProject -ProjectId $ProjectId
    $Group = Get-GitlabGroup -GroupId $DestinationGroup

    if ($PSCmdlet.ShouldProcess("$($Group.FullPath)", "$($PreserveForkRelationship ? "fork" : "copy") $($SourceProject.Path)")) {
        $NewProject = Invoke-GitlabApi POST "projects/$($SourceProject.Id)/fork" @{
            namespace_id           = $Group.Id
            name                   = $DestinationProjectName ?? $SourceProject.Name
            path                   = $DestinationProjectName ?? $SourceProject.Name
            mr_default_target_self = 'true'
        } -WhatIf:$WhatIfPreference

        if (-not $PreserveForkRelationship) {
            $NewProject | Remove-GitlabProjectForkRelationship
        }
    }
}

function Remove-GitlabProjectForkRelationship {
    [Alias("Remove-GitlabProjectFork")]
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact='High')]
    [OutputType([void])]
    param (
        [Parameter(ValueFromPipelineByPropertyName)]
        [string]
        $ProjectId = '.',

        [Parameter()]
        [string]
        $SiteUrl
    )

    $Project = Get-GitlabProject -ProjectId $ProjectId
    if (-not $Project.ForkedFromProjectId) {
        throw "Project $($Project.PathWithNamespace) does not have a fork"
    }
    $ForkedFromProject = Get-GitlabProject -ProjectId $Project.ForkedFromProjectId

    if ($PSCmdlet.ShouldProcess("$($Project.PathWithNamespace)", "remove fork relationship to $($ForkedFromProject.PathWithNamespace)")) {
        # https://docs.gitlab.com/api/project_forks/#delete-a-fork-relationship-between-projects
        Invoke-GitlabApi DELETE "projects/$($ProjectId)/fork" | Out-Null
        Write-Host "Removed fork relationship from $($Project.PathWithNamespace) (was $($ForkedFromProject.PathWithNamespace))"
    }
}

function New-GitlabProject {
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType('Gitlab.Project')]
    param (
        [Parameter(Position=0, Mandatory)]
        [Alias('Name')]
        [string]
        $ProjectName,

        [Parameter(ValueFromPipelineByPropertyName, ParameterSetName='Group')]
        [Alias('Group')]
        [string]
        $DestinationGroup,

        [Parameter(ParameterSetName = 'Personal')]
        [switch]
        $Personal,

        [Parameter()]
        [ValidateSet([VisibilityLevel])]
        [string]
        $Visibility = 'internal',

        [Parameter()]
        [uint]
        $BuildTimeout = 0,

        [switch]
        [Parameter()]
        $CloneNow,

        [Parameter()]
        [string]
        $SiteUrl
    )

    if ($DestinationGroup) {
        $Group = Get-GitlabGroup -GroupId $DestinationGroup
        if(-not $Group) {
            throw "DestinationGroup '$DestinationGroup' not found"
        }
        $NamespaceId = $Group.Id
    }
    if ($Personal) {
        $NamespaceId = $null # defaults to current user
    }

    $Request = @{
        name = $ProjectName
        namespace_id = $NamespaceId
        visibility = $Visibility
    }
    if ($BuildTimeout -gt 0) {
        $Request.build_timeout = $BuildTimeout
    }

    if ($PSCmdlet.ShouldProcess($NamespaceId, "create new project '$ProjectName' $($Request | ConvertTo-GitlabLogText)" )) {
        # https://docs.gitlab.com/ee/api/projects.html#create-project
        $Project = Invoke-GitlabApi POST "projects" -Body $Request | New-GitlabObject 'Gitlab.Project'

        if ($CloneNow) {
            git clone $Project.SshUrlToRepo
            Set-Location $ProjectName
        } else {
            $Project
        }
    }
}

# https://docs.gitlab.com/ee/api/projects.html#edit-project
function Update-GitlabProject {
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType('Gitlab.Project')]
    param (
        [Parameter(ValueFromPipelineByPropertyName)]
        [string]
        $ProjectId = '.',

        [Parameter()]
        [ValidateSet([VisibilityLevel])]
        [string]
        $Visibility,

        [Parameter()]
        [string]
        $Name,

        [Parameter()]
        [string]
        $Path,

        [Parameter()]
        [string]
        $DefaultBranch,

        [Parameter()]
        [string []]
        $Topics,

        [Parameter()]
        [ValidateSet('fetch', 'clone')]
        [string]
        $BuildGitStrategy,

        [Parameter()]
        [uint]
        $CiDefaultGitDepth,

        [Parameter()]
        [TrueOrFalse()][bool]
        $CiForwardDeployment,

        [Parameter()]
        [uint]
        $BuildTimeout = 0,

        [Parameter()]
        [ValidateSet('disabled', 'private', 'enabled')]
        [string]
        $RepositoryAccessLevel,

        [Parameter()]
        [ValidateSet('disabled', 'private', 'enabled')]
        [string]
        $BuildsAccessLevel,

        [Parameter()]
        [ValidateSet('disabled', 'private', 'enabled')]
        [string]
        $WikiAccessLevel,

        [Parameter()]
        [TrueOrFalse()][bool]
        $OnlyAllowMergeIfAllDiscussionsAreResolved,

        [Parameter()]
        [string]
        $SiteUrl
    )

    $Project = Get-GitlabProject $ProjectId

    $Request = @{}

    if ($BuildsAccessLevel) {
        $Request.builds_access_level = $BuildsAccessLevel
    }
    if ($BuildGitStrategy) {
        $Request.build_git_strategy = $BuildGitStrategy
    }
    if ($BuildTimeout -gt 0) {
        $Request.build_timeout = $BuildTimeout
    }
    if ($CiDefaultGitDepth) {
        $Request.ci_default_git_depth = $CiDefaultGitDepth
    }
    if ($PSBoundParameters.ContainsKey('CiForwardDeployment')){
        $Request.ci_forward_deployment_enabled = $CiForwardDeployment
    }
    if ($DefaultBranch) {
        $Request.default_branch = $DefaultBranch
    }
    if ($Name) {
        $Request.name = $Name
    }
    if ($PSBoundParameters.ContainsKey('OnlyAllowMergeIfAllDiscussionsAreResolved')) {
        $Request.only_allow_merge_if_all_discussions_are_resolved = $OnlyAllowMergeIfAllDiscussionsAreResolved
    }
    if ($Path) {
        $Request.path = $Path
    }
    if ($RepositoryAccessLevel) {
        $Request.repository_access_level = $RepositoryAccessLevel
    }
    if($PSBoundParameters.ContainsKey('Topics')) {
        if ($Topics) {
            $Request.topics = $Topics -join ','
        } else {
            $Request.topics = ''
        }
    }
    if ($Visibility) {
        $Request.visibility = $Visibility
    }
    if ($WikiAccessLevel) {
        $Request.wiki_access_level = $WikiAccessLevel
    }

    if ($PSCmdlet.ShouldProcess("$($Project.PathWithNamespace)", "update project ($($Request | ConvertTo-GitlabLogText))")) {
        Invoke-GitlabApi PUT "projects/$($Project.Id)" -Body $Request |
            New-GitlabObject 'Gitlab.Project'
    }
}

function Invoke-GitlabProjectArchival {
    [Alias('Archive-GitlabProject')]
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType('Gitlab.Project')]
    param (
        [Parameter(ValueFromPipelineByPropertyName)]
        [string]
        $ProjectId = '.',

        [Parameter()]
        [switch]
        $Graceful,

        [Parameter()]
        [string]
        $SiteUrl
    )

    $Project = Get-GitlabProject $ProjectId

    if ($PSCmdlet.ShouldProcess("$($Project.PathWithNamespace)", "archive")) {
        if ($Graceful) {
            Get-GitlabMergeRequest -ProjectId $Project.Id -State 'opened' -All | ForEach-Object {
                Close-GitlabMergeRequest -ProjectId $_.ProjectId -MergeRequestId $_.MergeRequestId | Out-Null
            }
            Get-GitlabIssue -ProjectId $Project.Id -State 'opened' -All | ForEach-Object {
                Close-GitlabIssue -ProjectId $_.ProjectId -IssueId $_.IssueId | Out-Null
            }
        }
        # https://docs.gitlab.com/ee/api/projects.html#archive-a-project
        Invoke-GitlabApi POST "projects/$($Project.Id)/archive" |
            New-GitlabObject 'Gitlab.Project'
    }
}

function Invoke-GitlabProjectUnarchival {
    [Alias('Unarchive-GitlabProject')]
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType('Gitlab.Project')]
    param (
        [Parameter(ValueFromPipelineByPropertyName)]
        [string]
        $ProjectId = '.',

        [Parameter()]
        [string]
        $SiteUrl
    )

    $Project = Get-GitlabProject $ProjectId

    if ($PSCmdlet.ShouldProcess("$($Project.PathWithNamespace)", "unarchive")) {
        # https://docs.gitlab.com/ee/api/projects.html#unarchive-a-project
        Invoke-GitlabApi POST "projects/$($Project.Id)/unarchive" |
            New-GitlabObject 'Gitlab.Project'
    }
}

function Get-GitlabProjectVariable {
    [CmdletBinding()]
    [OutputType('Gitlab.Variable')]
    param (
        [Parameter(ValueFromPipelineByPropertyName=$true)]
        [string]
        $ProjectId = '.',

        [Parameter(Position=0)]
        [string]
        $Key,

        [Parameter()]
        [string]
        $EnvironmentScope,

        [Parameter()]
        [uint]
        $MaxPages,

        [switch]
        [Parameter()]
        $All,

        [Parameter()]
        [string]
        $SiteUrl
    )

    $MaxPages = Resolve-GitlabMaxPages -MaxPages:$MaxPages -All:$All

    $ProjectId = Resolve-GitlabProjectId $ProjectId

    if ($Key) {
        $Query = @{}
        if ($EnvironmentScope) {
            $Query['filter[environment_scope]'] = $EnvironmentScope
        }
        try {
            # https://docs.gitlab.com/api/project_level_variables/#retrieve-a-single-variable
            Invoke-GitlabApi GET "projects/$ProjectId/variables/$Key" -Query $Query | New-GitlabObject 'Gitlab.Variable'
        }
        catch {
            if (-not (Test-GitlabNotFound $_)) {
                throw
            }
            $Scope = $EnvironmentScope ? " (environment scope '$EnvironmentScope')" : ''
            Write-Error -Message "Variable '$Key'$Scope not found in project $ProjectId" -Category ObjectNotFound -TargetObject $Key
        }
    }
    else {
        # https://docs.gitlab.com/api/project_level_variables/#list-project-variables
        Invoke-GitlabApi GET "projects/$ProjectId/variables" -MaxPages $MaxPages |
            New-GitlabObject 'Gitlab.Variable' |
            Where-Object { -not $EnvironmentScope -or $_.EnvironmentScope -eq $EnvironmentScope }
    }
}

function Set-GitlabProjectVariable {
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact='Medium')]
    [OutputType('Gitlab.Variable')]
    param (
        [Parameter(ValueFromPipelineByPropertyName)]
        [string]
        $ProjectId = '.',

        [Parameter(Mandatory, Position=0, ValueFromPipelineByPropertyName)]
        [string]
        $Key,

        [Parameter(Mandatory, Position=1, ValueFromPipelineByPropertyName)]
        [AllowNull()]
        [AllowEmptyString()]
        [string]
        $Value,

        [TrueOrFalse()][bool]
        [Parameter(ValueFromPipelineByPropertyName)]
        $Protect,

        [TrueOrFalse()][bool]
        [Parameter(ValueFromPipelineByPropertyName)]
        $Mask,

        [switch]
        [Parameter(ValueFromPipelineByPropertyName)]
        $Hidden,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]
        $EnvironmentScope,

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]
        $Description,

        [TrueOrFalse()][bool]
        [Parameter(ValueFromPipelineByPropertyName)]
        $ExpandVariables = $true,

        [switch]
        [Parameter()]
        $NoExpand,

        [Parameter()]
        [string]
        $SiteUrl
    )

    process {
        # under -WhatIf the value can come from a creation that was itself skipped
        if ([string]::IsNullOrEmpty($Value) -and -not $WhatIfPreference) {
            throw "Value for project variable '$Key' is empty"
        }
        if ($Hidden -and $PSBoundParameters.ContainsKey('Mask') -and -not $Mask) {
            throw "Project variable '$Key' can't be hidden without being masked"
        }

        if ($NoExpand) {
            $ExpandVariables = $false
        }

        $Request = @{
            value = $Value
            raw   = -not $ExpandVariables
        }
        if ($PSBoundParameters.ContainsKey('Protect')) {
            $Request.protected = $Protect
        }
        if ($PSBoundParameters.ContainsKey('Mask')) {
            $Request.masked = $Mask
        }
        if ($PSBoundParameters.ContainsKey('Description')) {
            $Request.description = $Description
        }
        $ScopeFilter = @{}
        if ($EnvironmentScope) {
            $ScopeFilter['filter[environment_scope]'] = $EnvironmentScope
        }

        $Project = Get-GitlabProject $ProjectId

        $ExistingVariable = Get-GitlabProjectVariable -ProjectId $Project.Id -Key $Key -EnvironmentScope $EnvironmentScope -ErrorAction SilentlyContinue
        $IsExistingVariable = [bool]$ExistingVariable
        if ($IsExistingVariable -and $ExistingVariable.Masked -and -not $PSBoundParameters.ContainsKey('Mask')) {
            # preserve the variable's masked flag on update
            $Request.masked = $true
        }

        # GitLab sets hidden only when it creates a variable, so changing it means recreating the variable
        $IsRecreate = $IsExistingVariable -and $PSBoundParameters.ContainsKey('Hidden') -and [bool]$ExistingVariable.Hidden -ne [bool]$Hidden
        if ($IsRecreate) {
            # keep what the caller didn't set
            if (-not $Request.ContainsKey('protected')) {
                $Request.protected = [bool]$ExistingVariable.Protected
            }
            if (-not $Request.ContainsKey('description') -and $ExistingVariable.Description) {
                $Request.description = $ExistingVariable.Description
            }
            if ($ExistingVariable.VariableType) {
                $Request.variable_type = $ExistingVariable.VariableType
            }
        }
        if (-not $IsExistingVariable -or $IsRecreate) {
            if ($Hidden) {
                $Request.masked_and_hidden = $true
                $Request.masked = $true
            }
            $Scope = $EnvironmentScope ? $EnvironmentScope : $ExistingVariable.EnvironmentScope
            if ($Scope) {
                $Request.environment_scope = $Scope
            }
        }

        # the update path carries the key too, so redaction can see it
        $Request.key = $Key

        $Action = $IsRecreate ? "recreate existing project variable ($Key) as $($Hidden ? 'hidden' : 'not hidden')" : "set $($IsExistingVariable ? 'existing' : 'new') project variable ($Key)"
        if ($PSCmdlet.ShouldProcess("$($Project.PathWithNamespace)", "$Action $($Request | ConvertTo-GitlabLogText)")) {
            if ($IsRecreate) {
                # https://docs.gitlab.com/api/project_level_variables/#delete-a-variable
                Invoke-GitlabApi DELETE "projects/$($Project.Id)/variables/$Key" -Query $ScopeFilter | Out-Null
                try {
                    # https://docs.gitlab.com/api/project_level_variables/#create-a-variable
                    Invoke-GitlabApi POST "projects/$($Project.Id)/variables" -Body $Request | New-GitlabObject 'Gitlab.Variable'
                }
                catch {
                    throw "Deleted project variable '$Key' from $($Project.PathWithNamespace) to recreate it, but creating it again failed, so it no longer exists: $($_.Exception.Message)"
                }
            }
            elseif ($IsExistingVariable) {
                # https://docs.gitlab.com/api/project_level_variables/#update-a-variable
                Invoke-GitlabApi PUT "projects/$($Project.Id)/variables/$Key" -Query $ScopeFilter -Body $Request | New-GitlabObject 'Gitlab.Variable'
            }
            else {
                # https://docs.gitlab.com/api/project_level_variables/#create-a-variable
                Invoke-GitlabApi POST "projects/$($Project.Id)/variables" -Body $Request | New-GitlabObject 'Gitlab.Variable'
            }
        }
    }
}

function Remove-GitlabProjectVariable {

    [CmdletBinding(SupportsShouldProcess, ConfirmImpact='High')]
    [OutputType([void])]
    param (
        [Parameter(Mandatory=$false)]
        [string]
        $ProjectId = '.',

        [Parameter(Mandatory=$true, Position=0)]
        [string]
        $Key,

        [Parameter(Mandatory=$false)]
        [string]
        $EnvironmentScope,

        [Parameter(Mandatory=$false)]
        [string]
        $SiteUrl
    )

    $Project = Get-GitlabProject $ProjectId

    $Query = @{}
    $Scope = ''
    if ($EnvironmentScope) {
        $Query['filter[environment_scope]'] = $EnvironmentScope
        $Scope = " (environment scope '$EnvironmentScope')"
    }

    if ($PSCmdlet.ShouldProcess("$($Project.PathWithNamespace)", "delete variable '$Key'$Scope")) {
        # https://docs.gitlab.com/api/project_level_variables/#delete-a-variable
        Invoke-GitlabApi DELETE "projects/$($Project.Id)/variables/$Key" -Query $Query | Out-Null
    }
}


function Rename-GitlabProjectDefaultBranch {
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact='High')]
    [OutputType('Gitlab.Project')]
    param (
        [Parameter(Position=0, Mandatory=$true)]
        [string]
        $NewDefaultBranch,

        [Parameter(Mandatory=$false)]
        [string]
        $SiteUrl
    )

    $Project = Get-GitlabProject -ProjectId '.'
    if (-not $Project) {
        throw "This cmdlet requires being run from within a gitlab project"
    }

    if ($Project.DefaultBranch -ieq $NewDefaultBranch) {
        throw "Default branch for $($Project.Name) is already $($Project.DefaultBranch)"
    }
    $OldDefaultBranch = $Project.DefaultBranch

    if ($PSCmdlet.ShouldProcess("$($Project.PathWithNamespace)", "change default branch from $OldDefaultBranch to $NewDefaultBranch")) {
        git checkout $OldDefaultBranch | Out-Null
        git pull -p | Out-Null
        git branch -m $OldDefaultBranch $NewDefaultBranch | Out-Null
        git push -u origin $NewDefaultBranch -o ci.skip | Out-Null
        Update-GitlabProject -DefaultBranch $NewDefaultBranch | Out-Null
        try {
            UnProtect-GitlabBranch -Name $OldDefaultBranch | Out-Null
        }
        catch {
            Write-Debug "UnProtect-GitlabBranch failed for '$OldDefaultBranch': $_"
        }
        Protect-GitlabBranch -Name $NewDefaultBranch | Out-Null
        git push --delete origin $OldDefaultBranch | Out-Null
        git remote set-head origin -a | Out-Null

        Get-GitlabProject -ProjectId $Project.Id
    }
}

function Get-GitlabProjectEvent {

    [CmdletBinding()]
    [OutputType('Gitlab.Event')]
    param (
        [Parameter(Position=0, Mandatory=$false)]
        [string]
        $ProjectId = '.',

        [Parameter(Mandatory=$False)]
        [GitlabDate()][string]
        $Before,

        [Parameter(Mandatory=$False)]
        [GitlabDate()][string]
        $After,

        [Parameter(Mandatory=$False)]
        [ValidateSet([SortDirection])]
        [string]
        $Sort,

        [Parameter(Mandatory=$false)]
        [int]
        $MaxPages = 1,

        [Parameter(Mandatory=$false)]
        [string]
        $SiteUrl
    )

    $ProjectId = Resolve-GitlabProjectId $ProjectId

    $Query = @{}
    if($Before) {
        $Query.before = $Before
    }
    if($After) {
        $Query.after = $After
    }
    if($Sort) {
        $Query.sort = $Sort
    }

    Invoke-GitlabApi GET "projects/$ProjectId/events" `
        -Query $Query -MaxPages $MaxPages -SiteUrl |
        New-GitlabObject 'Gitlab.Event'
}

function New-GitlabGroupToProjectShare {
    [CmdletBinding(SupportsShouldProcess)]
    [Alias('Share-GitlabProjectWithGroup')]
    [OutputType([void])]
    param (
        [Parameter(ValueFromPipelineByPropertyName)]
        [string]
        $ProjectId = '.',

        [Parameter(ValueFromPipelineByPropertyName)]
        [string]
        $GroupId,

        [Parameter(ValueFromPipelineByPropertyName)]
        [Alias('Access')]
        [AccessLevel()]
        [string]
        $GroupAccess,

        [Parameter()]
        [string]
        $SiteUrl
    )

    $AccessLiteral = Get-GitlabMemberAccessLevel $GroupAccess

    # https://docs.gitlab.com/api/projects/#share-a-project-with-a-group
    $Request = @{
        Method = 'POST'
        Path = "projects/$(Resolve-GitlabProjectId $ProjectId)/share"
        Body = @{
            group_id     = Resolve-GitlabGroupId $GroupId
            group_access = $AccessLiteral
        }
    }

    if ($PSCmdlet.ShouldProcess($ProjectId, "share project with group '$GroupId'")) {
        if (Invoke-GitlabApi @Request | Out-Null) {
            Write-Host "Successfully shared $ProjectId with $GroupId"
        }
    }
}

function Remove-GitlabGroupToProjectShare {

    [CmdletBinding(SupportsShouldProcess, ConfirmImpact='High')]
    [OutputType([void])]
    param (
        [Parameter(Position=0, ValueFromPipelineByPropertyName)]
        [string]
        $ProjectId = '.',

        [Parameter(Mandatory, Position=1)]
        [string]
        $GroupId,

        [Parameter()]
        [string]
        $SiteUrl
    )

    if ($PSCmdlet.ShouldProcess("project $ProjectId", "remove sharing with group '$GroupId'")) {
        # https://docs.gitlab.com/api/projects/#delete-a-shared-project-link-in-a-grou
        if (Invoke-GitlabApi DELETE "projects/$(Resolve-GitlabProjectId $ProjectId)/share/$(Resolve-GitlabGroupId $GroupId)" | Out-Null) {
            Write-Host "Removed sharing with $GroupId from project $ProjectId"
        }
    }
}

function Remove-GitlabProject {
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact='High')]
    [OutputType([void])]
    param (
        [Parameter(Position=0, Mandatory, ValueFromPipelineByPropertyName)]
        [string]
        $ProjectId,

        [Parameter()]
        [string]
        $SiteUrl
    )

    $Project = Get-GitlabProject -ProjectId $ProjectId

    if ($PSCmdlet.ShouldProcess("$($Project.PathWithNamespace)", "remove project")) {
        # https://docs.gitlab.com/ee/api/projects.html#delete-project
        Invoke-GitlabApi DELETE "projects/$($ProjectId)" | Out-Null
        Write-Host "Removed $($Project.PathWithNamespace)"
    }
}

function Add-GitlabProjectTopic {
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType('Gitlab.Project')]
    param (
        [Parameter(ValueFromPipelineByPropertyName)]
        [string]
        $ProjectId = '.',

        [Parameter(Mandatory, Position=0)]
        [string[]]
        $Topic
    )

    $Project        = Get-GitlabProject $ProjectId
    $ExistingTopics = @($Project.Topics | Where-Object { $_ })

    # GitLab matches topic names case-insensitively, so compare with -eq / -contains (not their case-sensitive forms)
    $NewTopics = @()
    foreach ($Requested in $Topic) {
        $Existing = $ExistingTopics | Where-Object { $_ -eq $Requested } | Select-Object -First 1
        if ($Existing) {
            if ($Existing -cne $Requested) {
                Write-Warning "$($Project.PathWithNamespace) already has topic '$Existing'; GitLab ignores a change in case alone. Use Update-GitlabTopic to rename the topic."
            }
        } elseif ($NewTopics -notcontains $Requested) {
            $NewTopics += $Requested
        }
    }

    if (-not $NewTopics) {
        Write-Verbose "No new topics to add to $($Project.PathWithNamespace)"
        return
    }

    if ($PSCmdlet.ShouldProcess("$($Project.PathWithNamespace)", "add topic ($($NewTopics -join ', '))")) {
        $Updated = Update-GitlabProject -ProjectId $Project.Id -Topics ($ExistingTopics + $NewTopics)
        foreach ($Requested in $NewTopics) {
            $Linked = @($Updated.Topics) | Where-Object { $_ -eq $Requested } | Select-Object -First 1
            if ($Linked -and $Linked -cne $Requested) {
                Write-Warning "GitLab added the existing topic '$Linked' to $($Project.PathWithNamespace) in place of '$Requested'. Use Update-GitlabTopic to rename the topic."
            }
        }
        $Updated
    }
}

function Remove-GitlabProjectTopic {
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact='High')]
    [OutputType('Gitlab.Project')]
    param (
        [Parameter(ValueFromPipelineByPropertyName)]
        [string]
        $ProjectId = '.',

        [Parameter(Mandatory, Position=0)]
        [string[]]
        $Topic
    )

    $Project        = Get-GitlabProject $ProjectId
    $ExistingTopics = @($Project.Topics | Where-Object { $_ })
    # -notcontains is case-insensitive, matching how GitLab identifies topics
    $NewTopics      = @($ExistingTopics | Where-Object { $Topic -notcontains $_ })

    if ($NewTopics.Count -eq $ExistingTopics.Count) {
        Write-Verbose "No topics to remove from $($Project.PathWithNamespace)"
        return
    }

    if ($PSCmdlet.ShouldProcess("$($Project.PathWithNamespace)", "remove topic ($($Topic -join ', '))")) {
        Update-GitlabProject -ProjectId $Project.Id -Topics $NewTopics
    }
}

# https://docs.gitlab.com/api/projects/#upload-a-project-avatar
function Set-GitlabProjectAvatar {
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType('Gitlab.Project')]
    param (
        [Parameter(ValueFromPipelineByPropertyName)]
        [string]
        $ProjectId = '.',

        [Parameter(Mandatory, Position=0)]
        [ValidateScript({ Test-GitlabAvatarSource $_ }, ErrorMessage="'{0}' is not a file or a data: URI")]
        [string]
        $Path,

        [Parameter()]
        [string]
        $SiteUrl
    )

    $Project = Get-GitlabProject $ProjectId

    if ($PSCmdlet.ShouldProcess("$($Project.PathWithNamespace)", "set avatar to $(Get-GitlabAvatarSourceText $Path)")) {
        Invoke-GitlabAvatarUpload -Path $Path -ApiPath "projects/$($Project.Id)" |
            New-GitlabObject 'Gitlab.Project'
    }
}

# https://docs.gitlab.com/api/projects/#remove-a-project-avatar
function Remove-GitlabProjectAvatar {
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact='High')]
    [OutputType('Gitlab.Project')]
    param (
        [Parameter(ValueFromPipelineByPropertyName)]
        [string]
        $ProjectId = '.',

        [Parameter()]
        [string]
        $SiteUrl
    )

    $Project = Get-GitlabProject $ProjectId

    if ($PSCmdlet.ShouldProcess("$($Project.PathWithNamespace)", "remove avatar")) {
        Invoke-GitlabApi PUT "projects/$($Project.Id)" -Body @{ avatar = '' } |
            New-GitlabObject 'Gitlab.Project'
    }
}
