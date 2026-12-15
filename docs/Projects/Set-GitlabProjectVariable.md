---
document type: cmdlet
external help file: GitlabCli-Help.xml
HelpUri: https://chris-peterson.github.io/pwsh-gitlab/#/Projects/Set-GitlabProjectVariable
Locale: en-US
Module Name: GitlabCli
ms.date: 12/14/2026
PlatyPS schema version: 2024-05-01
title: Set-GitlabProjectVariable
---

# Set-GitlabProjectVariable

## SYNOPSIS

Creates or updates a CI/CD variable for a GitLab project.

## SYNTAX

### __AllParameterSets

```
Set-GitlabProjectVariable [-Key] <string> [-Value] <string> [-ProjectId <string>] [-Protect <bool>]
 [-Mask <bool>] [-Hidden] [-EnvironmentScope <string>] [-Description <string>]
 [-ExpandVariables <bool>] [-NoExpand] [-SiteUrl <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## ALIASES

## DESCRIPTION

Sets a project-level CI/CD variable. If the variable already exists, it is updated; otherwise, a new variable is created. Variables can be protected, masked, or hidden, scoped to an environment, and have variable expansion enabled or disabled.

Pipe projects (for example, from `Get-GitlabProject`) to set the same variable on each of them. The value is never shown in `-WhatIf`, `-Confirm`, or `-Verbose` output.

## EXAMPLES

### Example 1: Create a simple variable

```powershell
Set-GitlabProjectVariable -Key "MY_VAR" -Value "my-value"
```

Creates or updates a variable named "MY_VAR".

### Example 2: Create a protected and masked variable

```powershell
Set-GitlabProjectVariable -Key "MY_SECRET" -Value "secret-value" -Protect $true -Mask $true
```

Creates a protected variable that is masked in job logs.

### Example 3: Create a variable without variable expansion

```powershell
Set-GitlabProjectVariable -Key "MY_VAR" -Value '$OTHER_VAR' -NoExpand
```

Creates a variable where the value is not expanded (useful for values containing $ characters).

### Example 4: Set a variable on several projects

```powershell
'mygroup/app-one', 'mygroup/app-two' | Get-GitlabProject |
    Set-GitlabProjectVariable DEPLOY_TOKEN $Token -Protect $true -Mask $true -NoExpand
```

### Example 5: Store a token as a hidden variable for one environment

```powershell
Set-GitlabProjectVariable DEPLOY_TOKEN $Token -Hidden -Protect $true -EnvironmentScope production -Description 'Deploy token'
```

Creates the variable hidden, so its value can't be read back, and scoped to the `production` environment. Run again with a new token, it updates the value and the variable stays hidden.

## PARAMETERS

### -Confirm

Prompts you for confirmation before running the cmdlet.

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: ''
SupportsWildcards: false
Aliases:
- cf
ParameterSets:
- Name: (All)
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -Description

A description of the variable, shown in the CI/CD settings.

```yaml
Type: System.String
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: true
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -EnvironmentScope

The environment scope of the variable, such as `production`, `review/*`, or `*` (all environments). When a key exists in several scopes, this names the one to update; a new variable is created in this scope. Defaults to the variable that has the key, or `*` for a new variable.

```yaml
Type: System.String
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: true
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -ExpandVariables

When true (default), GitLab will expand variable references in the value. Set to false to preserve literal values.

```yaml
Type: System.Boolean
DefaultValue: $true
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: true
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -Hidden

Creates the variable hidden: masked, and never shown again after creation, so its value can't be read back in the UI or through the API. Use it for a token a pipeline runs with. GitLab sets hidden only when it creates a variable, so when `-Hidden` (or `-Hidden:$false`) differs from an existing variable, the variable is deleted and created again with the new value, keeping its protected flag, description, type, and environment scope. `-WhatIf` and `-Confirm` cover the recreation. Leave it out to update a variable in place, hidden or not. Can't be combined with `-Mask $false`.

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: true
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -Key

The key (name) of the variable.

```yaml
Type: System.String
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: 0
  IsRequired: true
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: true
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -Mask

When true, the variable value is masked in job logs.

```yaml
Type: System.Boolean
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: true
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -NoExpand

When specified, disables variable expansion for this variable.

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -ProjectId

The ID or URL-encoded path of the project. Defaults to the current directory's git repository.

```yaml
Type: System.String
DefaultValue: .
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: true
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -Protect

When true, the variable is only available on protected branches and tags.

```yaml
Type: System.Boolean
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: true
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -SiteUrl

The URL of the GitLab site to connect to. If not specified, uses the default configured site.

```yaml
Type: System.String
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -Value

The value of the variable. Required, except under `-WhatIf`, where it may be empty because it comes from a step that was itself only previewed.

```yaml
Type: System.String
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: 1
  IsRequired: true
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: true
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -WhatIf

Runs the command in a mode that only reports what would happen without performing the actions.

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: ''
SupportsWildcards: false
Aliases:
- wi
ParameterSets:
- Name: (All)
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### CommonParameters

This cmdlet supports the common parameters: -Debug, -ErrorAction, -ErrorVariable,
-InformationAction, -InformationVariable, -OutBuffer, -OutVariable, -PipelineVariable,
-ProgressAction, -Verbose, -WarningAction, and -WarningVariable. For more information, see
[about_CommonParameters](https://go.microsoft.com/fwlink/?LinkID=113216).

## INPUTS

### System.String

You can pipe variable key-value pairs to this cmdlet.

### System.Boolean

Protect and Mask parameters accept boolean values from the pipeline.

### System.Management.Automation.SwitchParameter

Hidden accepts a value from the pipeline by property name.

## OUTPUTS

### Gitlab.Variable

Returns the created or updated GitLab variable object.

### System.Object

HIDE_ME

## NOTES

This cmdlet uses the GitLab Project Variables API.

## RELATED LINKS

- [GitLab Project Variables API](https://docs.gitlab.com/api/project_level_variables/)
- [Create a variable](https://docs.gitlab.com/api/project_level_variables/#create-a-variable)
- [Update a variable](https://docs.gitlab.com/api/project_level_variables/#update-a-variable)
- [Hidden variables](https://docs.gitlab.com/ci/variables/#hide-a-cicd-variable)
