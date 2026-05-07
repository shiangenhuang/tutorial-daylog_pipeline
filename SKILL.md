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
5. 描述內容通常為 `[識別號碼][遊戲名稱/作用名稱] 修改內容`，只不過有時是 merge 或其他訊息則不會依照此格式
6. 依照 `指定的輸出格式` 統整內容，對工作內容推估使用的時間，最小單位 0.5H，若有多項細碎類似內容則合併描述視為同一項

## 總結格式

1. 請完全按照要求的格式輸出，不要自行調整
2. 依據 Commit 內容的 `[遊戲/作用名稱]` 做分類，相同 遊戲/作用名稱 的內容當作一類
3. 模板如下
   ```
   [主標] 遊戲/作用名稱
   1. 做了什麼事情 ({{內容數表示}}) OOH
   2. 又做了什麼事情 ({{內容數表示}}) OOH
   ...(以此類推)

   [主標] 遊戲/作用名稱 (第二個類別)
   1. 做了什麼事情 ({{內容數表示}}) OOH
   2. 又做了什麼事情 ({{內容數表示}}) OOH
   ...(以此類推)
   ```
      3-1. 如果是遊戲，"主標" 則寫 「遊戲」
      3-2. 如果不是遊戲，"主標" 可寫 「作用名稱」，或是「其他」
      3-3. OOH 代表幾小時，如果無法推估則可不加，不需要標記實際時間

   **輸出舉例**
   ```
   [遊戲] 全盤消除
   1. 修正金幣未更新問題 ({{內容數表示}}) 0.5H
   ```
4. 做了什麼事情**禁止**直接從 commit 複製出來，請轉化後用非程式人員也能看懂的方式描述，使所有人都能看懂
5. 有時候需要合併好幾條 commit 的內容才能描述為一個完整的事情
   5-A. 請依照內容作判斷後轉述，並修改 `{{內容數表示}}` 為 `N條commit/N條commit` (如2/2)
   5-B. 如果只有一條 commit 則修改 `{{內容數表示}}` 為 `1/1`
6. 如果取得的描述難以理解，則進入路徑查看該條commit所修改的檔案，推測實際修改內容再回報
7. 全部以「繁體中文」撰寫，如遇到術語優先使用 中文(台灣) 的說法
8. 每個項目以較精簡的內容描述（說重點即可），不必過度描述用意
9. 輸出篇幅不宜過大，若發現總結完全篇幅超過450字，重新再濃縮總結一次，需保留輸出格式及推估時間
10. 輸出所有完整內容的最前及最後使用 "```" 包覆，以便複製貼上 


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