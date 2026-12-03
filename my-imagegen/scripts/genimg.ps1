param(
    [Parameter(Mandatory = $true)][string]$Prompt,
    [string]$OutFile,
    [string]$Size = '1024x1024',
    [string]$Model = 'gpt-image-2.6-sunburst'
)

$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$codexDir = if ($env:CODEX_HOME) { $env:CODEX_HOME } else { Join-Path $env:USERPROFILE '.codex' }
$configPath = Join-Path $codexDir 'config.toml'
if (-not (Test-Path -LiteralPath $configPath -PathType Leaf)) {
    throw '找不到 Codex 的 config.toml。请先在 Codex 中启用图像服务对应的 API Key 供应商。'
}

# shortcut: Read the simple provider settings written by the Codex UI. Use a TOML parser if other layouts need support.
$config = Get-Content -LiteralPath $configPath -Raw -Encoding UTF8
if ($config -match '"""|''''''') {
    throw '当前脚本支持 Codex 界面生成的常规供应商配置。config.toml 中的多行字符串暂不支持。'
}
$root = ($config -split '(?m)^[ \t]*\[', 2)[0]
$provider = [regex]::Match($root, '(?m)^[ \t]*model_provider[ \t]*=[ \t]*(?:"([A-Za-z0-9_-]+)"|''([A-Za-z0-9_-]+)'')[ \t]*(?:#[^\r\n]*)?\r?$')
if (-not $provider.Success) {
    throw '无法识别 Codex 当前的自定义供应商。请在 Codex 中选中已配置 API 请求地址的供应商。'
}

$providerId = $provider.Groups[1].Value + $provider.Groups[2].Value
$tablePrefix = '\[model_providers\.' + [regex]::Escape($providerId)
$section = [regex]::Match($config, '(?ms)^[ \t]*' + $tablePrefix + '\][ \t]*(?:#[^\r\n]*)?\r?\n(.*?)(?=^[ \t]*\[|\z)').Groups[1].Value
$settings = @{}
$settingPattern = '(?m)^[ \t]*(base_url|env_key|experimental_bearer_token|requires_openai_auth)[ \t]*=[ \t]*(?:"([^"\\\r\n]*)"|''([^''\r\n]*)''|(true|false))[ \t]*(?:#[^\r\n]*)?\r?$'
foreach ($setting in [regex]::Matches($section, $settingPattern)) {
    $settings[$setting.Groups[1].Value] = $setting.Groups[2].Value + $setting.Groups[3].Value + $setting.Groups[4].Value
}

$baseUri = $null
if (-not [uri]::TryCreate($settings['base_url'], [UriKind]::Absolute, [ref]$baseUri) -or
    $baseUri.Scheme -ne 'https' -or $baseUri.UserInfo -or $baseUri.Query -or $baseUri.Fragment) {
    throw '当前供应商需要配置有效的 HTTPS API 请求地址。'
}

if ($section -match '(?m)^[ \t]*(auth|gateway_oauth)[ \t]*=' -or
    $config -match ('(?m)^[ \t]*' + $tablePrefix + '\.(auth|gateway_oauth)(\.|\])')) {
    throw '当前供应商使用命令或 OAuth 凭据。请在 Codex 中选用以 API Key 访问图像服务的供应商。'
}
$key = $null
foreach ($credentialSetting in 'env_key', 'experimental_bearer_token') {
    if ($section -match ('(?m)^[ \t]*' + $credentialSetting + '[ \t]*=') -and
        -not $settings.ContainsKey($credentialSetting)) {
        throw '无法读取当前供应商的 API Key 配置。请检查 Codex 供应商设置。'
    }
}
if ($settings.ContainsKey('env_key')) {
    $key = [Environment]::GetEnvironmentVariable($settings['env_key'])
} elseif ($settings.ContainsKey('experimental_bearer_token')) {
    $key = $settings['experimental_bearer_token']
} elseif ($settings['requires_openai_auth'] -eq 'true') {
    $authPath = Join-Path $codexDir 'auth.json'
    if (Test-Path -LiteralPath $authPath -PathType Leaf) {
        try {
            $auth = Get-Content -LiteralPath $authPath -Raw -Encoding UTF8 | ConvertFrom-Json
            if (-not $auth.auth_mode -or $auth.auth_mode -eq 'api_key') {
                $key = $auth.OPENAI_API_KEY
            }
        } catch {
            throw '无法读取 Codex 的本地凭据文件。请检查当前 Codex 登录。'
        }
    }
}
if ($key -isnot [string] -or [string]::IsNullOrWhiteSpace($key)) {
    throw '找不到当前供应商的 API Key。请检查 Codex 的供应商配置和 API Key 登录方式。'
}

$endpoint = $baseUri.AbsoluteUri.TrimEnd('/') + '/images/generations'
$body = @{ model = $Model; prompt = $Prompt; n = 1; size = $Size } | ConvertTo-Json -Compress
$request = @{
    Uri = $endpoint
    Method = 'Post'
    Headers = @{ Authorization = "Bearer $key" }
    ContentType = 'application/json'
    Body = [Text.Encoding]::UTF8.GetBytes($body)
    UseBasicParsing = $true
    TimeoutSec = 180
    MaximumRedirection = 0
}
try {
    $response = Invoke-RestMethod @request
} catch {
    $status = $_.Exception.Response.StatusCode
    if ($status) {
        throw "图像 API 请求失败（HTTP $([int]$status)）。请检查供应商的图像接口和模型权限。"
    }
    throw '图像 API 请求失败。请检查供应商的 API 地址和网络连接。'
}

$firstImage = $response.data | Select-Object -First 1
$imageBase64 = $firstImage.b64_json
if (-not $imageBase64) {
    throw '图像 API 的响应缺少 data[0].b64_json。请使用兼容的图像服务。'
}
if (-not $OutFile) {
    $OutFile = 'genimg_' + (Get-Date -Format 'yyyyMMdd_HHmmss') + '.png'
}
$outputPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutFile)
[IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($outputPath)) | Out-Null
[IO.File]::WriteAllBytes($outputPath, [Convert]::FromBase64String($imageBase64))
Write-Output "IMAGE_SAVED: $outputPath"