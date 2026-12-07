<#
.SYNOPSIS
    PrismGrid Claude Code 一键配置脚本 (Windows PowerShell)

.DESCRIPTION
    安全合并更新 ~/.claude/settings.json（保留已有有效配置，遇畸形 JSON 立即中止），
    设置当前 PowerShell 会话环境变量，并可选通过 -Persist 写入当前用户级永久环境变量。
    支持通过环境变量 PRISMGRID_API_KEY 传入令牌，全程（含 -DryRun）绝不向终端打印明文密钥。

.EXAMPLE
    $env:PRISMGRID_API_KEY = "sk-替换为你的Claude分档令牌"
    .\scripts\setup-claude-code.ps1 -DryRun

.EXAMPLE
    $env:PRISMGRID_API_KEY = "sk-替换为你的Claude分档令牌"
    .\scripts\setup-claude-code.ps1 -Model "claude-sonnet-5" -Persist
#>

[CmdletBinding()]
param(
    [string]$ApiKey = "",
    [string]$BaseUrl = "",
    [string]$Model = "",
    [string]$SettingsPath = "",
    [switch]$Persist,
    [switch]$DryRun,
    [switch]$Help
)

$ErrorActionPreference = "Stop"

function Show-Usage {
    @"
PrismGrid Claude Code 一键配置脚本 (Windows PowerShell)

用法:
  `$env:PRISMGRID_API_KEY = "sk-你的Claude分档令牌"
  .\scripts\setup-claude-code.ps1 [选项]

  或显式传参:
  .\scripts\setup-claude-code.ps1 -ApiKey "sk-你的Claude分档令牌" [选项]

选项:
  -ApiKey <key>          可选（未传时读取环境变量 PRISMGRID_API_KEY，推荐使用环境变量避免历史记录泄露）
  -BaseUrl <url>         可选。PrismGrid 服务地址（默认: PRISMGRID_BASE_URL 或 https://prismgridapi.com）
  -Model <model_id>      可选。设置默认模型（如 claude-sonnet-5）；未指定时保留已有 ANTHROPIC_MODEL
  -SettingsPath <path>   可选。settings.json 路径（默认: ~/.claude/settings.json）
  -Persist               同时写入 Windows 用户级永久环境变量
  -DryRun                仅预览将要写入的配置（所有敏感值均脱敏显示），不修改本地文件或环境变量
  -Help                  显示此帮助信息

安全与兼容性说明:
  - 永不向终端输出明文密钥（包括 -DryRun 预览与后续提示命令）
  - 自动保留现有 settings.json 中的其他有效字段与 env 变量
  - 若现有 settings.json 存在语法错误或结构异常（非 JSON 对象 / env 非对象），立即中止且不覆盖原文件

示例:
  `$env:PRISMGRID_API_KEY = "sk-xxxxxx"
  .\scripts\setup-claude-code.ps1 -DryRun
  .\scripts\setup-claude-code.ps1 -Model "claude-sonnet-5" -Persist
"@
}

function Copy-RedactedNode {
    param(
        $Node,
        [string]$SecretValue = "",
        [string]$KeyName = "",
        [bool]$InEnv = $false
    )

    if ($null -eq $Node) {
        return $null
    }

    if ($Node -is [string]) {
        if ($InEnv -and ($KeyName -eq "ANTHROPIC_AUTH_TOKEN" -or $KeyName -match '(?i)(token|key|secret|password|passwd|credential|auth)')) {
            return "<REDACTED>"
        }
        if (-not [string]::IsNullOrEmpty($SecretValue)) {
            if ($Node -eq $SecretValue -or ($SecretValue.Length -ge 4 -and $Node.Contains($SecretValue))) {
                return "<REDACTED>"
            }
        }
        return $Node
    }

    if ($Node -is [System.Collections.IDictionary]) {
        $clone = [ordered]@{}
        foreach ($entry in $Node.GetEnumerator()) {
            $k = [string]$entry.Key
            $childInEnv = $InEnv -or ($k -eq "env")
            $clone[$k] = Copy-RedactedNode -Node $entry.Value -SecretValue $SecretValue -KeyName $k -InEnv $childInEnv
        }
        return $clone
    }

    if ($Node -is [System.Management.Automation.PSCustomObject]) {
        $clone = [ordered]@{}
        foreach ($prop in $Node.PSObject.Properties) {
            $k = [string]$prop.Name
            $childInEnv = $InEnv -or ($k -eq "env")
            $clone[$k] = Copy-RedactedNode -Node $prop.Value -SecretValue $SecretValue -KeyName $k -InEnv $childInEnv
        }
        return $clone
    }

    if ($Node -is [System.Collections.IList]) {
        $list = New-Object System.Collections.Generic.List[object]
        foreach ($item in $Node) {
            $list.Add((Copy-RedactedNode -Node $item -SecretValue $SecretValue -KeyName $KeyName -InEnv $InEnv))
        }
        return ,($list.ToArray())
    }

    return $Node
}

if ($Help) {
    Show-Usage
    exit 0
}

if ([string]::IsNullOrWhiteSpace($ApiKey)) {
    $ApiKey = [string]$env:PRISMGRID_API_KEY
}
$ApiKey = $ApiKey.Trim()

if ([string]::IsNullOrWhiteSpace($ApiKey)) {
    [Console]::Error.WriteLine("错误：请通过环境变量 PRISMGRID_API_KEY 或 -ApiKey 提供 PrismGrid Claude 分档令牌。运行 -Help 查看用法。")
    exit 1
}

if ([string]::IsNullOrWhiteSpace($BaseUrl)) {
    if (-not [string]::IsNullOrWhiteSpace($env:PRISMGRID_BASE_URL)) {
        $BaseUrl = [string]$env:PRISMGRID_BASE_URL
    } else {
        $BaseUrl = "https://prismgridapi.com"
    }
}

# 去除末尾斜杠与多余的 /v1
$cleanBaseUrl = $BaseUrl.Trim().TrimEnd("/")
if ($cleanBaseUrl.EndsWith("/v1")) {
    $cleanBaseUrl = $cleanBaseUrl.Substring(0, $cleanBaseUrl.Length - 3).TrimEnd("/")
}

if ($cleanBaseUrl -notmatch '^https?://[^\s/]+') {
    [Console]::Error.WriteLine("错误：-BaseUrl 无效（需以 http:// 或 https:// 开头）: $cleanBaseUrl")
    exit 1
}

$Model = $Model.Trim()

if (-not $ApiKey.StartsWith("sk-")) {
    Write-Warning "令牌未以 sk- 开头，请确认是否复制完整。"
}

if ([string]::IsNullOrWhiteSpace($SettingsPath)) {
    $SettingsPath = Join-Path $HOME ".claude\settings.json"
}

# 严格读取并校验现有 settings.json（遇畸形 JSON 立即中止，绝不覆盖）
$config = [ordered]@{}
if (Test-Path -LiteralPath $SettingsPath) {
    if (Test-Path -LiteralPath $SettingsPath -PathType Container) {
        [Console]::Error.WriteLine("错误：目标配置路径是目录而非文件: $SettingsPath")
        exit 1
    }

    try {
        $raw = [System.IO.File]::ReadAllText($SettingsPath, [System.Text.Encoding]::UTF8)
    } catch {
        [Console]::Error.WriteLine("错误：无法读取现有配置文件 ($SettingsPath): $($_.Exception.Message)")
        exit 1
    }

    $trimmedRaw = $raw.Trim()
    if ([string]::IsNullOrWhiteSpace($trimmedRaw)) {
        [Console]::Error.WriteLine("错误：现有配置文件为空，不是有效的 JSON 对象，已中止写入: $SettingsPath")
        exit 1
    }

    if (-not ($trimmedRaw.StartsWith("{") -and $trimmedRaw.EndsWith("}"))) {
        [Console]::Error.WriteLine("错误：现有配置文件根节点必须是 JSON 对象 ({...})，已中止写入: $SettingsPath")
        exit 1
    }

    try {
        $parsed = ConvertFrom-Json -InputObject $trimmedRaw
    } catch {
        [Console]::Error.WriteLine("错误：现有配置文件不是合法 JSON，已中止写入以避免覆盖原配置 ($SettingsPath): $($_.Exception.Message)")
        exit 1
    }

    if ($null -eq $parsed -or -not ($parsed -is [System.Management.Automation.PSCustomObject])) {
        [Console]::Error.WriteLine("错误：现有配置文件根节点必须是 JSON 对象 ({...})，已中止写入: $SettingsPath")
        exit 1
    }

    foreach ($prop in $parsed.PSObject.Properties) {
        $config[$prop.Name] = $prop.Value
    }
}

$envMap = [ordered]@{}
if ($config.Contains("env")) {
    $existingEnv = $config["env"]
    if ($null -eq $existingEnv -or -not ($existingEnv -is [System.Management.Automation.PSCustomObject])) {
        [Console]::Error.WriteLine("错误：现有配置文件中的 env 字段必须是 JSON 对象，已中止写入: $SettingsPath")
        exit 1
    }
    foreach ($prop in $existingEnv.PSObject.Properties) {
        $envMap[$prop.Name] = $prop.Value
    }
}

$envMap["ANTHROPIC_BASE_URL"] = $cleanBaseUrl
$envMap["ANTHROPIC_AUTH_TOKEN"] = $ApiKey
$envMap["CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC"] = "1"
if (-not [string]::IsNullOrWhiteSpace($Model)) {
    $envMap["ANTHROPIC_MODEL"] = $Model
}
$config["env"] = $envMap

if ($DryRun) {
    $redactedConfig = Copy-RedactedNode -Node $config -SecretValue $ApiKey
    $redactedJson = $redactedConfig | ConvertTo-Json -Depth 100
    Write-Host "[Dry Run] 目标文件: $SettingsPath"
    Write-Host "[Dry Run] 注意：敏感字段已脱敏显示为 <REDACTED>，未修改本地文件或环境变量。"
    Write-Host $redactedJson
    if ($Persist) {
        $persistNames = @("ANTHROPIC_BASE_URL", "ANTHROPIC_AUTH_TOKEN", "CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC")
        if (-not [string]::IsNullOrWhiteSpace($Model)) {
            $persistNames += "ANTHROPIC_MODEL"
        }
        Write-Host ("[Dry Run] 将同时写入 User 级环境变量: " + ($persistNames -join ", "))
    }
    exit 0
}

$jsonOutput = $config | ConvertTo-Json -Depth 100

$settingsDir = Split-Path -Parent $SettingsPath
if (-not [string]::IsNullOrWhiteSpace($settingsDir) -and -not (Test-Path -LiteralPath $settingsDir)) {
    New-Item -ItemType Directory -Path $settingsDir -Force | Out-Null
}

if (Test-Path -LiteralPath $SettingsPath) {
    $timestamp = Get-Date -Format "yyyyMMddHHmmss"
    $backupPath = "$SettingsPath.bak.$timestamp"
    Copy-Item -LiteralPath $SettingsPath -Destination $backupPath -Force
    Write-Host "已备份原有配置至: $backupPath"
}

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$tmpDir = if ([string]::IsNullOrWhiteSpace($settingsDir)) { (Get-Location).Path } else { $settingsDir }
$tmpPath = Join-Path $tmpDir (".settings.json.tmp." + [System.Guid]::NewGuid().ToString("N"))
try {
    [System.IO.File]::WriteAllText($tmpPath, ($jsonOutput + "`n"), $utf8NoBom)
    Move-Item -LiteralPath $tmpPath -Destination $SettingsPath -Force
} finally {
    if (Test-Path -LiteralPath $tmpPath) {
        Remove-Item -LiteralPath $tmpPath -Force -ErrorAction SilentlyContinue
    }
}

# 同步当前会话环境变量
$env:ANTHROPIC_BASE_URL = $cleanBaseUrl
$env:ANTHROPIC_AUTH_TOKEN = $ApiKey
$env:CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC = "1"
if (-not [string]::IsNullOrWhiteSpace($Model)) {
    $env:ANTHROPIC_MODEL = $Model
}

if ($Persist) {
    [Environment]::SetEnvironmentVariable("ANTHROPIC_BASE_URL", $cleanBaseUrl, "User")
    [Environment]::SetEnvironmentVariable("ANTHROPIC_AUTH_TOKEN", $ApiKey, "User")
    [Environment]::SetEnvironmentVariable("CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC", "1", "User")
    if (-not [string]::IsNullOrWhiteSpace($Model)) {
        [Environment]::SetEnvironmentVariable("ANTHROPIC_MODEL", $Model, "User")
    }
    Write-Host "已同步写入 Windows 用户级永久环境变量（新终端自动生效）。"
}

$testModel = if ([string]::IsNullOrWhiteSpace($Model)) { "claude-sonnet-5" } else { $Model }

Write-Host ""
Write-Host "Claude Code 已成功配置为 PrismGrid 后端！" -ForegroundColor Green
Write-Host "  配置文件: $SettingsPath"
Write-Host "  服务地址: $cleanBaseUrl"
if (-not [string]::IsNullOrWhiteSpace($Model)) {
    Write-Host "  默认模型: $Model"
}
Write-Host ""
Write-Host "下一步："
Write-Host "  1. 验证连通性并列出当前令牌全部可用模型（不产生对话计费）："
Write-Host "     `$env:PRISMGRID_API_KEY = `"<你的令牌>`"; python scripts\test-connection.py"
Write-Host "  2. 如需实测对话响应（显式指定 --model，将产生少量 Token 费用）："
Write-Host "     `$env:PRISMGRID_API_KEY = `"<你的令牌>`"; python scripts\test-connection.py --protocol anthropic --model `"$testModel`""
Write-Host "  3. 直接运行 claude 启动会话。"
