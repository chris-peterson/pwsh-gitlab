---
document type: cmdlet
external help file: GitlabCli-Help.xml
HelpUri: https://chris-peterson.github.io/pwsh-gitlab/#/Groups/Set-GitlabGroupVariable
Locale: en-US
Module Name: GitlabCli
ms.date: 12/14/2026
PlatyPS schema version: 2024-05-01
title: Set-GitlabGroupVariable
---

# Set-GitlabGroupVariable

## SYNOPSIS

Creates or updates a CI/CD variable at the group level.

## SYNTAX

### __AllParameterSets

```
Set-GitlabGroupVariable [-Key] <string> [-Value] <string> -GroupId <string> [-Protect <bool>]
 [-Mask <bool>] [-Hidden] [-EnvironmentScope <string>] [-Description <string>]
 [-ExpandVariables <bool>] [-NoExpand] [-SiteUrl <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## ALIASES

## DESCRIPTION

Creates a new CI/CD variable or updates an existing one at the group level. Supports options for masking or hiding the variable value, protecting it for protected branches only, scoping it to an environment, and controlling variable expansion. The value is never shown in `-WhatIf`, `-Confirm`, or `-Verbose` output.

## EXAMPLES

### Example 1: Create a simple variable

```powershell
Set-GitlabGroupVariable -GroupId "my-group" -Key "MY_VAR" -Value "my-value"
```

Creates or updates the variable "MY_VAR" with the value "my-value".

### Example 2: Create a protected and masked variable

```powershell
Set-GitlabGroupVariable -GroupId "my-group" -Key "MY_SECRET" -Value "secret123" -Protect $true -Mask $true
```

Creates a variable that is only available on protected branches and masked in job logs.

### Example 3: Create a variable without expansion

```powershell
Set-GitlabGroupVariable -GroupId "my-group" -Key "MY_RAW" -Value '$VAR' -NoExpand
```

Creates a variable where the value is treated as raw text and not expanded.

### Example 4: Store a token as a hidden variable for one environment

```powershell
Set-GitlabGroupVariable -GroupId "my-group" DEPLOY_TOKEN $Token -Hidden -Protect $true -EnvironmentScope production -Description 'Deploy token'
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

The environment scope of the variable, such as `production`, `review/*`, or `*` (all environments). When a key exists in several scopes, this names the one to update; a new variable is created in this scope. Defaults to the variable that has the key, or `*` for a new variable. Environment scopes on group variables need GitLab Premium or Ultimate.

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

Whether to expand variable references in the value. Defaults to true.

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

### -GroupId

The ID or URL-encoded path of the group.

```yaml
Type: System.String
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: Named
  IsRequired: true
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

The key (name) of the variable to create or update.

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
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -Mask

Whether to mask the variable value in job logs. Masked values must meet certain requirements (length, no special characters, etc.).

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

When specified, the variable value is treated as raw text and variable references are not expanded.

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

### -Protect

Whether to only expose this variable to protected branches and tags.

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

The value of the variable.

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
  ValueFromPipelineByPropertyName: false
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

The GroupId can be provided via the pipeline by property name.

### System.Boolean

The Protect, Mask, and ExpandVariables parameters can be provided via the pipeline by property name.

### System.Management.Automation.SwitchParameter

Hidden accepts a value from the pipeline by property name.

## OUTPUTS

### Gitlab.Variable

Returns the created or updated GitLab variable object.

### System.Object

HIDE_ME

## NOTES

This cmdlet automatically determines whether to create or update the variable based on whether it already exists.

## RELATED LINKS

- [GitLab Group-level Variables API - Create variable](https://docs.gitlab.com/ee/api/group_level_variables.html#create-variable)
- [GitLab Group-level Variables API - Update variable](https://docs.gitlab.com/ee/api/group_level_variables.html#update-variable)
