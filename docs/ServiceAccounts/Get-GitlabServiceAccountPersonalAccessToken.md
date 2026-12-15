---
document type: cmdlet
external help file: GitlabCli-Help.xml
HelpUri: https://chris-peterson.github.io/pwsh-gitlab/#/ServiceAccounts/Get-GitlabServiceAccountPersonalAccessToken
Locale: en-US
Module Name: GitlabCli
ms.date: 12/14/2026
PlatyPS schema version: 2024-05-01
title: Get-GitlabServiceAccountPersonalAccessToken
---

# Get-GitlabServiceAccountPersonalAccessToken

## SYNOPSIS

Lists a group service account's personal access tokens.

## SYNTAX

### __AllParameterSets

```
Get-GitlabServiceAccountPersonalAccessToken [-GroupId] <string> [-ServiceAccountId] <int>
 [[-State] <string>] [[-Revoked] <bool>] [[-Search] <string>] [[-ExpiresBefore] <string>]
 [[-ExpiresAfter] <string>] [[-CreatedBefore] <string>] [[-CreatedAfter] <string>]
 [[-LastUsedBefore] <string>] [[-LastUsedAfter] <string>] [[-Sort] <string>] [[-MaxPages] <uint>]
 [[-SiteUrl] <string>] [-All] [<CommonParameters>]
```

## ALIASES

## DESCRIPTION

Lists the personal access tokens of a group service account through the group's service account API, so it works for an Owner of the top-level group where the instance lets Owners manage service accounts. `Get-GitlabPersonalAccessToken -UserId` reads the instance-wide endpoint, which only an administrator can use.

Use it before creating or revoking a token: to find out whether the account already has a token with a given name, when that token expires, and what scopes it has. Revoked and expired tokens are included unless you filter them out.

Each token carries `GroupId`, so the output pipes into `Remove-GitlabServiceAccountPersonalAccessToken`.

Requires GitLab 17.11 or later.

## EXAMPLES

### Example 1: List a service account's tokens

```powershell
Get-GitlabServiceAccount -GroupId 'my-group' -Username 'deploy-bot' | Get-GitlabServiceAccountPersonalAccessToken
```

Lists every token of the `deploy-bot` service account, revoked and expired ones included.

### Example 2: Find the active tokens with a name

```powershell
Get-GitlabServiceAccount -GroupId 'my-group' -Username 'deploy-bot' |
    Get-GitlabServiceAccountPersonalAccessToken -State active -Search 'deploy'
```

Returns the active tokens whose name contains `deploy`, for example to decide whether a new one is needed.

### Example 3: Revoke the tokens that expire within a month

```powershell
Get-GitlabServiceAccountPersonalAccessToken -GroupId 'my-group' -ServiceAccountId 123 -State active -ExpiresBefore (Get-Date).AddMonths(1) |
    Remove-GitlabServiceAccountPersonalAccessToken
```

Revokes each active token that expires within a month, prompting for each one.

## PARAMETERS

### -All

Retrieve all results by automatically paginating through all available pages.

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

### -CreatedAfter

Returns only tokens created after this date and time.

```yaml
Type: System.String
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: 8
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -CreatedBefore

Returns only tokens created before this date and time.

```yaml
Type: System.String
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: 7
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -ExpiresAfter

Returns only tokens that expire after this date.

```yaml
Type: System.String
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: 6
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -ExpiresBefore

Returns only tokens that expire before this date.

```yaml
Type: System.String
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: 5
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -GroupId

The ID or path of the service account's group. Bound by property name from `Get-GitlabServiceAccount -GroupId` output.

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

### -LastUsedAfter

Returns only tokens last used after this date and time.

```yaml
Type: System.String
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: 10
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -LastUsedBefore

Returns only tokens last used before this date and time.

```yaml
Type: System.String
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: 9
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -MaxPages

The maximum number of pages to retrieve. GitLab returns 20 results per page by default.

```yaml
Type: System.UInt32
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: 12
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -Revoked

When true, returns only revoked tokens; when false, only tokens that are not revoked. Omit it to return both.

```yaml
Type: System.Boolean
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: 3
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -Search

Returns only tokens whose name contains this text.

```yaml
Type: System.String
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: 4
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -ServiceAccountId

The service account's user ID. Bound by property name (`Id`) from `Get-GitlabServiceAccount` output.

```yaml
Type: System.Int32
DefaultValue: ''
SupportsWildcards: false
Aliases:
- Id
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

### -SiteUrl

The URL of the GitLab site to connect to. If not specified, uses the default configured site.

```yaml
Type: System.String
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: 13
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -Sort

The order to return tokens in.

```yaml
Type: System.String
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: 11
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -State

`active` returns only active tokens, and `inactive` only expired or revoked ones. `all` needs GitLab 19.6 or later. Omit it to return every token.

```yaml
Type: System.String
DefaultValue: ''
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: 2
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

The group ID, by property name.

### System.Int32

The service account ID, by property name (`ServiceAccountId` or `Id`).

## OUTPUTS

### Gitlab.PersonalAccessToken

The service account's tokens, each with the `GroupId` it was listed from.

## NOTES

## RELATED LINKS

- [List all personal access tokens for a group service account](https://docs.gitlab.com/api/service_accounts/#list-all-personal-access-tokens-for-a-group-service-account)
