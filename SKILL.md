---
name: git-work-daily-report-summary
description: 當使用者詢問當日日報等需求時，執行腳本從本機 git 狀態中掃描出當日所有 commit 描述並做總結
---

# 當日Git之Commit描述統計總結

## 操作流程

### 若 `scan_work.txt` 檔案不存在或為空值，則
1. 執行 `git-work-daily-report-summary\references\scan_work.ps1` 腳本。
2. 若在 powershell 環境，執行完後，執行指令
   ```
   chcp 65001 | Out-Null; [Console]::OutputEncoding = [System.Text.Encoding]::UTF8; [System.IO.File]::WriteAllText("臨時腳本路徑", [System.IO.File]::ReadAllText("臨時腳本路徑"), (New-Object System.Text.UTF8Encoding($true))); Write-Host "Converted to UTF-8 with BOM"
   ```
   後再使用
3. 執行`scan_work.ps1`後，不要讀取 console 輸出的任何內容，而是直接使用產出的 `scan_work.txt` 文字檔來閱讀

### 若 `scan_work.txt` 檔案存在且不為空值
4. 閱讀文字檔的內容後自己進行整理，`scan_work.txt` 檔案的內容格式說明如下
   ```
   Path: 資料夾路徑
      建立時間 (Hash) 作者名稱: 描述內容
      建立時間2 (Hash) 作者名稱: 描述內容
      建立時間3 (Hash) 作者名稱: 描述內容
      ...
   ----------------------------------------
   ```
   這樣表示為一個 Git ，若有操作多個 Git 則會不斷重複，當中也包含 submodule
   不同資料夾有可能會放置相同專案，如果發現重複的內容，你必須將他們視為同一個動作（Hash值會是一樣的）
5. Commit 描述格式分為「新格式（結構化）」與「舊格式（向下相容）」兩種：

   **新格式（三段式）：**
   ```
   [project] feature | subtask | 狀態tag
   ```
   - `[project]`：專案/遊戲名稱 → 對應日報的「分類」
   - `feature`：功能層級描述 → 對應日報的「事由」
   - `subtask`：實際完成的子任務 → 對應日報的「產出」
   - `狀態tag`：完成度標記，規則如下：
     - `done` = 100%（已完成，可測試）
     - `wip數字` = 進行中，數字為百分比（如 `wip60`）
     - `wip數字,原因` = 進行中且有等待條件（如 `wip80,待美術`）
   
   範例：
   ```
   [織毛線] 斷線重連機制 | 完成資料結構設計 | done
   [織毛線] 斷線重連機制 | game log串接board service | wip60
   [三消] AI篩選201-400關 | 從2982筆篩出238關候選 | wip80,待跳關功能
   ```

   **舊格式（向下相容）：**
   - 格式為 `[項目名稱] 做的事`（無 `|` 分隔符）
   - AI 將「做的事」同時作為事由和產出，完成度預設為 `100%`
   - 如果找不到 `[項目名稱]`，只看到類似 `test: xxx`、`fix: xxx` 這類 conventional commit 格式，則使用該 git repo 的資料夾名稱作為 `[項目名稱]`

6. 依照 `指定的輸出格式` 統整內容，對工作內容推估使用的時間，最小單位 0.5H，若有多項細碎類似內容則合併描述視為同一項
   6-1. **同 project + 同 feature** 的多筆 commit 必須合併到同一條事由下，subtask 串成產出清單

## 總結格式

1. 請完全按照要求的格式輸出，不要自行調整
2. 依據 Commit 內容的 `[project]` 做分類，相同 project 的內容當作一類
3. 使用以下純文字格式輸出（事由與產出必須分開，不得相同）：
   ```
   [分類名稱]
   - 事由：[project] feature描述（功能層級）
     產出：subtask完成描述 完成度
     時數：Xh

   [分類名稱2]
   - 事由：[project] feature描述
     產出：subtask1 完成度；subtask2 完成度
     時數：Xh
   ```
   3-1. 如果是遊戲，分類格式為 `[遊戲] 遊戲名稱`
   3-2. 如果不是遊戲，分類格式為 `[作用名稱]`（例如 `[Infra]`、`[流程改善]`、`[其他]`）
   3-3. 每個項目包含三行：事由、產出、時數
   3-4. 分類之間空一行
   3-5. 同 project + 同 feature 的多筆 commit 合併為一條，subtask 用分號串接
4. 完成度轉換規則（直接從狀態 tag 轉換，禁止自行推測）：
   - `done` 或無 tag → `100%`
   - `wip數字` → `XX%（持續）`
   - `wip數字,原因` → `XX%，待 [原因] 後繼續`
5. 事由與產出的差異（⚠️ 兩者絕對不能相同）：
   - **事由** = 為什麼做（feature 層級，背景與目標）
   - **產出** = 做到什麼程度（subtask 層級，可驗收結果）
6. 做了什麼事情**禁止**直接從 commit 複製出來，請轉化後用非程式人員也能看懂的方式描述
7. 有時候需要合併好幾條 commit 的內容才能描述為一個完整的事情
   7-A. 同 project + 同 feature 的 commit 合併為一條事由，subtask 各自列出
   7-B. 例如多條 `test: test audio`、`test: play audio` 的 commit 應合併為一項
8. 如果取得的描述難以理解，則進入路徑查看該條 commit 所修改的檔案，推測實際修改內容再回報
9. 全部以「繁體中文」撰寫，如遇到術語優先使用 中文(台灣) 的說法
10. 每個項目以較精簡的內容描述（說重點即可），不必過度描述用意
11. 英文縮寫必須補充中文說明（例如 `os_framework` → `平台框架 os_framework`）
12. 分類歸屬判斷規則：
    12-1. 若 commit message 有 `[項目名稱]` 格式，以該名稱分類
    12-2. 若 commit 為 `test:`、`fix:` 等 conventional commit 格式且無 `[項目名稱]`，根據 commit 的實際用途歸類
    12-3. 同一件事的 commit 可能分散在不同 repo，請合理歸類

   **輸出舉例（新格式 commit）**
   ```
   [遊戲] 織毛線
   - 事由：[織毛線] 開發斷線重連同步 Server 流程
     產出：完成資料結構設計 100%；game log 串接 board service 60%（持續）
     時數：2.5h
   - 事由：[織毛線] 收集活動功能開發
     產出：UI 客製化改動評估完成 100%
     時數：0.5h

   [遊戲] 三消
   - 事由：[三消] AI 輔助篩選 201~400 關關卡資料
     產出：從 2,982 筆篩選出 238 關候選 80%，待跳關功能修正後繼續
     時數：3h

   [Infra]
   - 事由：[Infra] 撰寫 iOS Audio crash 測試環境
     產出：測試環境建置完成 100%
     時數：3h
   ```

   **輸出舉例（舊格式 commit，無 | 分隔）**
   ```
   [遊戲] 織毛線
   - 事由：[織毛線] 規格書閱讀
     產出：衛星 App 規格書閱讀完成 100%
     時數：0.5h
   ```


## 注意注意！

### 請完全依照以下重點實做，絕對不能違反，做任何動作前先檢查

+ 執行前務必務必，一定要，必須要將當前執行的 console 輸入輸出設定為 UTF-8，並確認是否輸出有亂碼
+ 步驟都一步一步做，不要濃縮操作發到控制台，避免誤判錯誤訊息！
+ [請不要忽略] 生成出來臨時執行用的檔案如果執行環境為 powershell，執行前需再檢查一遍執行腳本是否已正確使用 `UTF-8 with BOM` 儲存，確認完後等半秒再執行，如果不是指定格式則重新檢查
+ 生成出來臨時執行用的檔案如果執行環境為 powershell，執行前需再檢查一遍執行腳本是否已正確使用 `UTF-8 with BOM` 儲存，確認完後等半秒再執行，如果不是指定格式則重新檢查
+ 除了 `scan_work.txt` 以外，生成臨時用的檔案請自己記住名稱，跑完後刪除，切勿動到其他不該動的檔案！
+ 絕對不要直接執行 `git-work-daily-report-summary\references\scan_work.ps1` 參考用檔案。
+ 如果遇到亂碼問題，一律使用 UTF-8 來解析或重試，優先把控制台報錯修正而不是完成日報目的
+ 如果執行期間，即使腳本尚未跑完，一發現 console 出現非路徑的亂碼，直接打斷執行，先嘗試解決亂碼問題再重試
+ 務必執行到參考檔案 `git-work-daily-report-summary\references\scan_work.ps1` 中的每個流程，不要只為了完成目的而直接執行內容
+ [請不要忽略] 除非要求，絕對絕對不要直接執行逐行 git 操作
+ [For powershell] 若發現輸出的 `scan_work.txt` 內容無法閱讀，從 powershell 印出來的檔案是 `亂碼`，先嘗試執行以下指令再開啟
   ```
   chcp 65001 | Out-Null; [Console]::OutputEncoding = [System.Text.Encoding]::UTF8; [System.IO.File]::WriteAllText("scan_work.txt", [System.IO.File]::ReadAllText("scan_work.txt"), (New-Object System.Text.UTF8Encoding($true))); Write-Host "Converted to UTF-8 with BOM"
   ```
+ [重要] 如果git沒有查到異動 `scan_work.txt` 會顯示類似 "本日無Git異動😃" 的內容：若發現輸出的 `scan_work.txt` 內容是 `空的` 或是 `亂碼` ， **即使你看得懂** 都要 _視為**錯誤**_，重新檢查所有流程是否有環節發生錯誤

## 錯誤修正！

+ 如果出現了 `執行腳本出現 $_.FullName 為 null 的錯誤` ，那一定是你腳本編碼格式存錯了！ 不要去修正他，修正你的存檔編碼！
+ 不要再耍白癡了，每次都完全按照 SKILL 的描述執行好嗎！