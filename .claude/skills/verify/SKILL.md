---
name: verify
description: 執行專案完整驗證並回報證據。完成開發任務並提交後、開 PR 之前使用。
---
1. 執行 `git status --short` 與 `git diff --stat`，確認變更範圍。
2. 執行 `pwsh scripts/verify.ps1`；任務有指定驗證指令時，原樣執行該指令。
3. 讀取 `artifacts/verify-report.md`。
4. 結束代碼非 0：貼出失敗步驟的完整錯誤，說明根因，修正後重跑。
5. 結束代碼為 0：回報 commit SHA、各步驟結果、每個 SKIPPED 步驟與原因。
6. 變更涉及登入、授權、輸入驗證、檔案上傳或 SQL 時，對照 `docs/SECURITY.md` 逐項說明。

規則：
- 沒有執行的測試不得宣稱通過。
- 不得刪除、略過或放寬測試。
- 不得部署，不得連線正式資料庫。
