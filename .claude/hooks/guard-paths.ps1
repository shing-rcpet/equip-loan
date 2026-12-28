#Requires -Version 7.4
# PreToolUse hook：只允許寫入 -Allow 列出的目錄。結束代碼 2 會阻擋工具呼叫。
param([Parameter(Mandatory)][string]$Allow)

try {
    [Console]::InputEncoding = [System.Text.Encoding]::UTF8
    [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
    $payload = [Console]::In.ReadToEnd() | ConvertFrom-Json
    $target = $payload.tool_input.file_path
    if (-not $target) { throw '工具輸入沒有 file_path' }

    $root = git -C $payload.cwd rev-parse --show-toplevel
    if (-not $root) { throw '找不到 Git 根目錄' }

    $full = [System.IO.Path]::GetFullPath($target, $payload.cwd)
    $relative = [System.IO.Path]::GetRelativePath($root, $full).Replace('\', '/')
    foreach ($prefix in $Allow -split ',') {
        if ($relative.StartsWith($prefix.Trim(), [StringComparison]::OrdinalIgnoreCase)) { exit 0 }
    }
    throw "此角色只能寫入：$Allow（嘗試寫入 $relative）"
}
catch {
    [Console]::Error.WriteLine($_.Exception.Message)
    exit 2
}
