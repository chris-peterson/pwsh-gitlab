---
document type: cmdlet
external help file: GitlabCli-Help.xml
HelpUri: https://chris-peterson.github.io/pwsh-gitlab/#/Projects/Remove-GitlabProjectVariable
Locale: en-US
Module Name: GitlabCli
ms.date: 12/14/2026
PlatyPS schema version: 2024-05-01
title: Remove-GitlabProjectVariable
---

# Remove-GitlabProjectVariable

## SYNOPSIS

Deletes a CI/CD variable from a GitLab project.

## SYNTAX

### __AllParameterSets

```
Remove-GitlabProjectVariable [-Key] <string> [-ProjectId <string>] [-EnvironmentScope <string>]
 [-SiteUrl <string>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## ALIASES

## DESCRIPTION

Removes a project-level CI/CD variable. The cmdlet prompts for confirmation before deletion due to the destructive nature of this operation.

## EXAMPLES

### Example 1: Delete a variable

```powershell
Remove-GitlabProjectVariable -Key "MY_VAR"
```

Deletes the variable named "MY_VAR" from the current project.

### Example 2: Delete a variable without confirmation

```powershell
Remove-GitlabProjectVariable -Key "MY_VAR" -Confirm:$false
```

Deletes the variable without prompting for confirmation.

### Example 3: Delete a variable from one environment scope

```powershell
Remove-GitlabProjectVariable -Key "DEPLOY_TOKEN" -EnvironmentScope staging
```

Deletes the `staging` variable named "DEPLOY_TOKEN" and leaves the key in other scopes.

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

### -EnvironmentScope

Removes only the variable in this environment scope, such as `production`. Required when the key exists in several scopes.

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

### -Key

The key (name) of the variable to delete.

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
  ValueFromPipelineByPropertyName: false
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

## OUTPUTS

### None

This cmdlet does not produce output.

### System.Object

HIDE_ME

### System.Void

N/A

## NOTES

This operation has a high confirmation impact due to the destructive nature of variable deletion.

## RELATED LINKS

- [GitLab Project Variables API](https://docs.gitlab.com/ee/api/project_level_variables.html)
- [Delete Variable](https://docs.gitlab.com/ee/api/project_level_variables.html#delete-a-variable)
