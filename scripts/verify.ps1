#Requires -Version 7.4
param(
    [switch]$SkipE2E,
    [switch]$SkipIntegration,
    [string]$BaseRef = 'origin/main',
    [string]$AllowedPaths = ''
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false
$env:DOTNET_CLI_UI_LANGUAGE = 'en'
$env:OPENSPEC_TELEMETRY = '0'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$root = Split-Path $PSScriptRoot -Parent
$artifacts = Join-Path $root 'artifacts'
New-Item -ItemType Directory -Force $artifacts | Out-Null
$results = [System.Collections.Generic.List[object]]::new()
$allowed = @($AllowedPaths -split ',' | ForEach-Object { $_.Trim().Replace('\', '/').TrimEnd('/') } | Where-Object { $_ })

function Invoke-Step([string]$Name, [string]$Dir, [scriptblock]$Action, [string]$FailPattern) {
    Write-Host "==> $Name"
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $status = 'PASS'
    Push-Location (Join-Path $root $Dir)
    try {
        $global:LASTEXITCODE = 0
        $output = & $Action 2>&1 | ForEach-Object { Write-Host $_; "$_" }
        if ($LASTEXITCODE -ne 0) { $status = 'FAIL' }
        if ($FailPattern -and (($output -join "`n") -match $FailPattern)) { $status = 'FAIL' }
    }
    catch {
        Write-Host $_
        $status = 'FAIL'
    }
    finally { Pop-Location }
    $results.Add([pscustomobject]@{ Step = $Name; Status = $status; Seconds = [int]$sw.Elapsed.TotalSeconds })
}

function Add-Skipped([string]$Name, [string]$Reason) {
    $results.Add([pscustomobject]@{ Step = $Name; Status = "SKIPPED（$Reason）"; Seconds = 0 })
}

if ($allowed.Count -gt 0) {
    Invoke-Step '變更範圍' '.' {
        if (git status --porcelain) { throw '有未提交或未追蹤的檔案，先提交再驗證' }
        $files = @(git -c core.quotepath=false diff --name-only --no-renames "$BaseRef...HEAD")
        if ($LASTEXITCODE -ne 0) { throw "無法與 $BaseRef 比較" }
        $outside = @($files | Where-Object {
            $file = $_
            -not ($allowed | Where-Object { $file -ceq $_ -or $file.StartsWith("$_/", [StringComparison]::Ordinal) })
        })
        if ($outside.Count -gt 0) { throw "變更超出 AllowedPaths：$($outside -join ', ')" }
    }
}
else { Add-Skipped '變更範圍' '未指定 AllowedPaths' }

if (-not (Test-Path (Join-Path $root 'openspec/config.yaml'))) { Add-Skipped 'OpenSpec 規格' '尚未導入 OpenSpec' }
else { Invoke-Step 'OpenSpec 規格' '.' { openspec validate --all --strict --no-interactive } }

if (-not (Test-Path (Join-Path $root 'contracts/*.yaml'))) { Add-Skipped 'API 契約' '尚無契約' }
else {
    Invoke-Step 'API 契約' '.' {
        npx -y '@redocly/cli@2' lint --extends=minimal @(Get-ChildItem contracts -Filter *.yaml | ForEach-Object { "contracts/$($_.Name)" })
    }
}

Invoke-Step '後端格式' '.' { dotnet format EquipLoan.slnx --verify-no-changes }
Invoke-Step '後端建置' '.' { dotnet build EquipLoan.slnx -c Release }
Invoke-Step '單元測試' '.' { dotnet test tests/UnitTests -c Release --no-build --logger 'trx;LogFileName=unit.trx' --results-directory artifacts/test-results }
if ($SkipIntegration) { Add-Skipped '整合測試' '-SkipIntegration' }
else { Invoke-Step '整合測試' '.' { dotnet test tests/IntegrationTests -c Release --no-build --logger 'trx;LogFileName=integration.trx' --results-directory artifacts/test-results } }
Invoke-Step '前端 Lint' 'src/Frontend' { npm run lint }
Invoke-Step '前端型別' 'src/Frontend' { npm run typecheck }
Invoke-Step '前端測試' 'src/Frontend' { npm run test }
Invoke-Step '前端建置' 'src/Frontend' { npm run build }

if ($SkipE2E) { Add-Skipped 'E2E 測試' '-SkipE2E' }
elseif (-not (Test-Path (Join-Path $root 'tests/E2ETests/package.json'))) { Add-Skipped 'E2E 測試' '尚未建立' }
else {
    Invoke-Step 'E2E 測試' 'tests/E2ETests' {
        # 步驟 13 設定開發用 JWT 後，E2E 以 staff 角色呼叫 API；此 Token 只在 Development 環境有效
        $web = Join-Path $root 'src/Backend/EquipLoan.Web'
        if (Select-String -Path "$web/appsettings.Development.json" -Pattern 'dotnet-user-jwts' -Quiet) {
            $env:E2E_TOKEN = dotnet user-jwts create --project $web --name e2e --role staff --valid-for 1h --output token
            if ($LASTEXITCODE -ne 0) { throw '無法產生 E2E Token' }
        }
        npx playwright test
    }
}

# dotnet list package 發現弱點時結束代碼仍為 0，改以輸出的嚴重度判定
Invoke-Step 'NuGet 弱點' '.' { dotnet list EquipLoan.slnx package --vulnerable --include-transitive } '\b(High|Critical)\b'
Invoke-Step 'npm 弱點' 'src/Frontend' { npm audit --audit-level=high }

$failed = @($results | Where-Object Status -eq 'FAIL')
$report = @(
    '# 驗證報告', ''
    "- Commit：$(git -C $root rev-parse HEAD)"
    "- 有未提交變更：$([bool](git -C $root status --porcelain))"
    "- 時間：$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss zzz')"
    "- 結論：$($failed.Count -eq 0 ? 'PASS' : 'FAIL')", ''
    '| 步驟 | 結果 | 秒 |', '| --- | --- | --- |'
    $results | ForEach-Object { "| $($_.Step) | $($_.Status) | $($_.Seconds) |" }
)
$report | Set-Content (Join-Path $artifacts 'verify-report.md') -Encoding utf8
$results | Format-Table -AutoSize | Out-Host
Write-Host '報告：artifacts/verify-report.md'
exit ($failed.Count -gt 0 ? 1 : 0)
