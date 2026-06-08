# For Windows PowerShell: 讓主控台字碼頁改為 UTF-8
chcp 65001 | Out-Null

# For Windows PowerShell: 💡 新增：強制將終端機輸出編碼設為 UTF-8，解決中文 Commit 變成亂碼的問題
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$PSDefaultParameterValues['Out-File:Encoding'] = 'utf8'

# 設定你的專案根目錄 (支援多個，請以陣列格式填寫)
$ProjectRoots = @(
    "D:\Github_igs",
    "D:\Github_igs_my"
)

# 設定你的所有分身 (用 | 隔開，不需反斜線)
# 例如：搜尋名字有 "John" 或 "Wei" 或 Email 有 "company"
$MyIdentities = "shiangenhuang"

# 設定要掃描的日期 (留空代表今天，格式例如: "2024-05-01")
$TargetDate = ""

$logOutput = ""
# 先建立及清空空檔案
$logOutput | Out-File "scan_work.txt" -Encoding utf8

# 定義要忽略的資料夾清單 (PowerShell 預設不分大小寫)
$IgnoreDirs = @(
    '.creator', '.cursor', '.cursorignore', 'build-templates', 'buildOption', 
    'build_deps', 'doc', 'extensions', 'library', 'native', 'node_modules', 
    'preview-template', 'profiles', 'settings', 'temp', 'zImage'
)

# 定義一個遞迴函數，手動控制遍歷過程以實現「剪枝」加速
# Git 目錄內只走 .gitmodules 標示的 submodule path，無 .gitmodules 則不再往下遞迴
function Get-GitReposRecursive {
    param (
        [string]$CurrentPath
    )

    $gitPath = Join-Path $CurrentPath ".git"
    $isGitRepo = Test-Path $gitPath

    if ($isGitRepo) {
        # 輸出此 Git repo（.git 可能是檔案=submodule 或目錄=主專案）
        Write-Output (Get-Item $gitPath -Force)

        # 只透過 .gitmodules 決定要遞迴哪些 submodule path
        $gitmodulesPath = Join-Path $CurrentPath ".gitmodules"
        if (Test-Path $gitmodulesPath) {
            $submodulePaths = Get-Content $gitmodulesPath |
            Where-Object { $_ -match '^\s*path\s*=\s*(.+)$' } |
            ForEach-Object { $Matches[1].Trim() }
            foreach ($sp in $submodulePaths) {
                $fullPath = Join-Path $CurrentPath $sp
                if (Test-Path $fullPath -PathType Container) {
                    Get-GitReposRecursive -CurrentPath $fullPath
                }
            }
        }
        return
    }

    # 非 Git 目錄：維持原有邏輯，遍歷子資料夾繼續尋找 Git repo
    $subDirs = Get-ChildItem -Path $CurrentPath -Directory -Force -ErrorAction SilentlyContinue
    foreach ($dir in $subDirs) {
        if ($dir.Name -eq ".git") { continue }
        if ($IgnoreDirs -contains $dir.Name) { continue }
        Get-GitReposRecursive -CurrentPath $dir.FullName
    }
}

# 執行自定義函數並將結果存入 $gitTargets
# 使用 @(...) 強制轉為陣列，避免只有一個結果時 .Count 屬性報錯
$gitTargets = @()
foreach ($root in $ProjectRoots) {
    if (Test-Path $root) {
        Write-Host "🔍 正在掃描目錄 $root (包含 Submodule)..." -ForegroundColor Green
        $gitTargets += @(Get-GitReposRecursive -CurrentPath $root | Where-Object { $_ -and $_.FullName })
    }
    else {
        Write-Host "⚠️ 找不到目錄，略過掃描: $root" -ForegroundColor Yellow
    }
}

# 確保唯一性，避免多個根目錄導致重複掃描
$gitTargets = $gitTargets | Sort-Object -Property FullName -Unique

Write-Host "✅ 目錄掃描完畢！總共找到 $($gitTargets.Count) 個 Git 專案/Submodule。" -ForegroundColor Magenta

if ([string]::IsNullOrWhiteSpace($TargetDate)) {
    $dateObj = Get-Date
}
else {
    $dateObj = Get-Date $TargetDate
}

Write-Host "⏳ 開始比對 $($dateObj.ToString('yyyy-MM-dd')) 的 commit 紀錄..." -ForegroundColor Green
Write-Host "========================================"

$since = $dateObj.ToString("yyyy-MM-ddT00:00:00")
$until = $dateObj.ToString("yyyy-MM-ddT23:59:59")
$seenHashes = @{}

$gitTargets | ForEach-Object {
    # 💡 終極解法：捨棄 .Parent，一律用 Split-Path 取得上層目錄路徑！
    $repoPath = Split-Path -Path $_.FullName -Parent
    Push-Location $repoPath

    # --source 搭配 %S：在同一次 git log 中取得每筆 commit 的來源 ref，不需額外查分支
    # 原理是 --source 參數讓 git log 在遍歷時記錄每筆 commit 是透過哪個 ref 到達的，透過 %S 格式輸出。用 %x09（tab）作為分隔符把 %S 附在每行末尾，PowerShell 端再拆開：如果 %D 為空就用 %S 的來源 ref 補上分支名稱。
    # 取捨：--source 的分支歸屬由 Git 遍歷順序決定，無法像之前那樣自訂「當前分支優先、main/master 次之」的優先順序。但對日報用途來說，它給的分支名稱通常是合理的，而且速度會快非常多。
    $commits = git log HEAD --all --source --since="$since" --until="$until" --author="$MyIdentities" --date=format:'%m-%d %H:%M:%S' --abbrev=10 --format='%ad (%h) %an(@%D): %s%x09%S' 2>$null

    if (-not $commits) {
        Pop-Location
        return
    }

    $uniqueCommits = @()
    foreach ($c in @($commits)) {
        $sourceRef = ''
        if ($c -match '\t([^\t]+)$') {
            $sourceRef = $Matches[1] -replace '^refs/heads/', '' -replace '^refs/remotes/', ''
        }
        $c = $c -replace '\t[^\t]*$', ''

        if ($c -match '\(([a-f0-9]+)\)') {
            $hash = $Matches[1]
            if (-not $seenHashes.ContainsKey($hash)) {
                $seenHashes[$hash] = $true
                if ($c -match '@\)\:' -and $sourceRef) {
                    $c = $c -replace '@\)\:', "@$sourceRef):"
                }
                $uniqueCommits += $c
            }
        }
    }
    
    if ($uniqueCommits.Count -gt 0) {
        Write-Host "📁 專案: $(Split-Path $repoPath -Leaf)" -ForegroundColor Yellow
        $uniqueCommits | ForEach-Object { Write-Host "   $_" }
        Write-Host "----------------------------------------" -ForegroundColor Cyan
        
        $logOutput += "Path: $($repoPath)" + [System.Environment]::NewLine
        $uniqueCommits | ForEach-Object { $logOutput += "   $_" + [System.Environment]::NewLine }
        $logOutput += "----------------------------------------" + [System.Environment]::NewLine
    }
    
    Pop-Location
}
Write-Host "🎉 全部檢查完畢！" -ForegroundColor Green

if ([string]::IsNullOrWhiteSpace($logOutput)) {
    Write-Host "$($dateObj.ToString('yyyy-MM-dd')) 無Git異動😃" -ForegroundColor Cyan
    "$($dateObj.ToString('yyyy-MM-dd')) 無Git異動😃" | Out-File "scan_work.txt" -Encoding utf8
}
else {
    $logOutput | Out-File "scan_work.txt" -Encoding utf8
}

Write-Host "🎉 輸出 scan_work.txt 檔案！" -ForegroundColor Green

Write-Host $logOutput

Write-Host "🎉 呼叫 Agent 生成工作日誌...請稍等..." -ForegroundColor Green

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
opencode run "生成工作日誌, 完成後將結果寫入 $ScriptDir\scan_work_result.txt (純文字格式)" -f "$ScriptDir\Skill.md" -f "$ScriptDir\scan_work.txt"

# 等待 Agent 產出結果後，解析純文字格式並寫入 time_tracker.html
$resultFile = "$ScriptDir\scan_work_result.txt"
if (Test-Path $resultFile) {
    Write-Host "`n📋 scan_work_result.txt 內容：" -ForegroundColor Cyan
    Write-Host "========================================" -ForegroundColor Cyan
    Get-Content $resultFile -Encoding utf8 | ForEach-Object { Write-Host $_ }
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host ""
    $lines = Get-Content $resultFile -Encoding utf8
    $samples = @()
    $currentCat = $null
    $currentItems = @()
    $currentReason = $null
    $currentOutput = $null

    foreach ($line in $lines) {
        $trimmed = $line.Trim()
        if (-not $trimmed) { continue }

        # 匹配分類標題: [xxx] 或 [xxx] yyy
        if ($trimmed -match '^\[.+\]' -and $trimmed -notmatch '^- ') {
            if ($currentCat) {
                $itemsJs = ($currentItems -join ",`n    ")
                $samples += "  { cat: '$currentCat', items: [`n    $itemsJs`n  ]}"
            }
            $currentCat = $trimmed -replace "'", "\'"
            $currentItems = @()
            continue
        }

        # 匹配新格式項目: - 事由：xxx
        if ($trimmed -match '^-\s+事由：(.+)$') {
            # 事由行：開始一個新項目，暫存事由名稱
            $currentReason = $Matches[1] -replace "'", "\'"
            continue
        }

        # 匹配產出行: 產出：xxx
        if ($trimmed -match '^產出：(.+)$') {
            $currentOutput = $Matches[1] -replace "'", "\'"
            continue
        }

        # 匹配時數行: 時數：Xh
        if ($trimmed -match '^時數：([\d.]+)\s*h') {
            $hours = $Matches[1]
            $reason = $currentReason
            $output = $currentOutput
            if (-not $reason) { $reason = $output }
            if (-not $output) { $output = "$reason 100%" }
            $currentItems += "{ reason: '$reason', output: '$output', commits: 1, hours: $hours }"
            $currentReason = $null
            $currentOutput = $null
            continue
        }

        # 向下相容舊格式: - 名稱 數字h
        if ($trimmed -match '^-\s+(.+?)\s+([\d.]+)\s*h\s*$') {
            $name = $Matches[1] -replace "'", "\'"
            $hours = $Matches[2]
            $currentItems += "{ reason: '$name', output: '$name 100%', commits: 1, hours: $hours }"
        }
        elseif ($trimmed -match '^- (.+)$') {
            $name = $Matches[1] -replace "'", "\'"
            $currentItems += "{ reason: '$name', output: '$name 100%', commits: 1, hours: 0 }"
        }
    }
    # 最後一組
    if ($currentCat) {
        $itemsJs = ($currentItems -join ",`n    ")
        $samples += "  { cat: '$currentCat', items: [`n    $itemsJs`n  ]}"
    }

    if ($samples.Count -gt 0) {
        $samplesJs = "const SAMPLES = [`n" + ($samples -join ",`n") + "`n];"
        $newBlock = "// __SAMPLES_START__`n$samplesJs`n// __SAMPLES_END__"

        $htmlPath = "$ScriptDir\time_tracker.html"
        $htmlContent = [System.IO.File]::ReadAllText($htmlPath, [System.Text.Encoding]::UTF8)
        $pattern = '(?s)// __SAMPLES_START__.*?// __SAMPLES_END__'
        $htmlContent = [regex]::Replace($htmlContent, $pattern, $newBlock)
        [System.IO.File]::WriteAllText($htmlPath, $htmlContent, (New-Object System.Text.UTF8Encoding($true)))

        Write-Host "✅ 已將結果寫入 time_tracker.html" -ForegroundColor Green
        Start-Process $htmlPath
        Write-Host "🌐 已開啟瀏覽器" -ForegroundColor Green
    }
    else {
        Write-Host "⚠️ 無法解析 scan_work_result.txt，請手動檢查" -ForegroundColor Yellow
    }
}
else {
    Write-Host "⚠️ 找不到 scan_work_result.txt，Agent 可能尚未產出結果" -ForegroundColor Yellow
}