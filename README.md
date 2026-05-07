## 工作流程概述

1. 工作內容描述在Commit log
    - 因為腳本會撈Git Commit Log
    - 有些庶務工作例如開會, 或是技術文件閱讀, 沒有實質的code變更
        - 建議在一個私人Git Repo(Local就好), 寫下 commit log
2. 執行`scan_work.ps1`, 撈出指定User的`git commit log`
    - 腳本會掃取當天的所有commit log
3. 透過Agent CLI, 運用`SKILL.md`, 整理產生符合格式的工作日報

## 使用方式

### 方法一(設定簡單, 但是速度較慢):
只使用Cursor, Antigravity IDE

日常工作紀錄:

- 設定`scan_work.ps1`中的`$ProjectRoots`和`$MyIdentities`
- 將工作內容盡可能寫在Commit log中
- 如果是庶務工作, 則將工作內容寫在一個Local的Git Repo (例如`D:\my-work-log-repo`)

報表生成:

- 開啟Cursor, Antigravity IDE
- 執行`scan_work.ps1`, 會產生出`scan_work.txt`
- 叫Agent用`SKILL.md`, 整理產生符合格式的工作日報


### 方法二(設定較複雜, 但是速度較快):
需求:

要安裝 Agent CLI, 例如Cursor CLI, Gemini CLI

環境設定:
1. 建個私人倉庫例如 `D:\my-work-log-repo`

2. 將`scan_work.ps1`, `SKILL.md` 複製到`D:\my-work-log-repo`
2.1. 依照不同的Agent CLI 修改`scan_work.ps1`的最後一行
    例如: 如果是Cursor CLI, 則將`scan_work.ps1`的最後一行修改為: `agent run "生成工作日誌"`
    例如: 如果是Gemini CLI, 則將`scan_work.ps1`的最後一行修改為: `gemini -p "生成工作日誌"`
    

3. 編輯`C:\Users\<username>\Documents\WindowsPowerShell\Microsoft.PowerShell_profile.ps1`

```
function write-work-log {
    param(
        [string]$Message,
        [string]$RepoPath = "D:\my-work-log-repo"
    )
    if (-not $Message) {
        Write-Host "沒有變更需要儲存，故不執行 git commit。"
        return
    }
    
    git -C $RepoPath commit --allow-empty -m $Message
    git -C $RepoPath push

}

function generate-work-log-report {
    $dir = "D:\my-work-log-repo"
    
    Push-Location $dir
    
    & "$dir\scan_work.ps1"
    
    Pop-Location
}
```

日常工作紀錄:

打開Terminal, 輸入 `write-work-log "今天做了什麼事情"`

報表生成:

打開Terminal, 輸入 `generate-work-log-report`一鍵整理產生符合格式的工作日報
