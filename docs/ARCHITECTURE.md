# ARCHITECTURE

標示「預定」的項目尚未實作，由括號內的 change-id 建立。

## 後端分層與相依方向

`Web → Infrastructure → Application → Core`。內層不參照外層：專案之間的方向由專案參照決定；Core 與 Application 不使用 EF Core、ASP.NET Core 與 Npgsql，由 `tests/UnitTests/LayerDependencyTests.cs` 檢查。

| 專案 | 放什麼 | 不放什麼 |
| --- | --- | --- |
| `EquipLoan.Core` | 實體、狀態轉換、商業規則、`BusinessRuleException` | 資料庫、HTTP |
| `EquipLoan.Application` | 每個功能的服務、Repository 介面、資料範圍的授權 | EF Core、ASP.NET Core |
| `EquipLoan.Infrastructure` | `AppDbContext`、EF 設定、Repository、Migration、背景工作、寄信 | 商業規則 |
| `EquipLoan.Web` | 端點、請求與回應型別、驗證、登入、錯誤轉換 | 商業規則、直接查詢資料庫 |

每層以功能分資料夾（ADR-0004），例如 `EquipLoan.Core/Equipment/`、`EquipLoan.Web/Equipment/`。

### 已有的共用基礎

| 項目 | 位置 | 用途 |
| --- | --- | --- |
| `ICurrentUser` | Application／Web | 目前使用者的 ID、是否為管理員 |
| `IUnitOfWork` | Application／Infrastructure | 儲存變更；版本衝突轉為 `StaleVersionException` |
| `IAuditTrail` | Application／Infrastructure | 在同一筆交易寫入稽核 |
| `EntityTag` | Web | 版本與 `ETag`、`If-Match` 的轉換 |
| `ApplicationExceptionHandler` | Web | 例外轉為 404、409、412 |
| 後備授權 Policy | Web／`Program.cs` | 沒有標示的端點一律要求登入 |

## 前端結構

| 位置 | 內容 |
| --- | --- |
| `src/Frontend/src/App.tsx` | 全部路由與主選單（ADR-0006） |
| `src/Frontend/src/features/<模組>/` | 該模組的頁面、元件、API 呼叫與測試 |
| `src/Frontend/src/components/` | 兩個以上模組共用的元件 |
| `src/Frontend/src/services/api.ts` | 唯一呼叫 `fetch` 的地方；所有失敗轉為 `ApiError` |

模組之間不互相匯入，共用的內容移到 `components/` 或 `services/`。API 型別由 `contracts/*.yaml` 以 `openapi-typescript` 產生，不手寫。

## 資料流

以「核准申請」為例（預定，`add-loan-approval`）：

1. 前端送出請求，帶 `If-Match` 與登入 Cookie。
2. Web 檢查登入與輸入格式，呼叫 Application 的服務。
3. Application 取出申請，檢查目前使用者是否為核准人。
4. Core 檢查狀態能否轉換，並改變狀態。
5. Application 記錄稽核，呼叫 `IUnitOfWork.SaveChangesAsync`。
6. Infrastructure 以一筆交易寫入申請、稽核與待寄信件。
7. Web 回傳更新後的資料與新的 `ETag`。

背景工作（預定）沒有 HTTP 請求，操作者固定為 `system`：

| 工作 | 時機 | change-id |
| --- | --- | --- |
| 待核准的申請失效 | 起日結束後 | `add-loan-approval` |
| 已核准未領取的申請失效 | 迄日結束後 | `add-loan-handover` |
| 寄出待寄信件 | 持續 | `add-registration` |
| 到期與逾期通知 | 每天 | `add-loan-notifications` |
| 借用紀錄去識別化 | 每天 | `add-data-retention` |

背景工作可重複執行，中斷後重跑的結果相同。畫面與規則不依賴背景工作已經執行：判斷能否核准或借出時，同時檢查日期；送出申請時，在同一筆交易先把該設備已過期的申請改為失效，再寫入新申請（ADR-0008）。

## 跨模組約定

- 端點路徑為 `/api/<複數名詞>`；契約檔為 `contracts/<複數名詞>.yaml`，與實際端點一致，由整合測試檢查。
- 錯誤一律使用 RFC 9457 Problem Details。

| 狀態碼 | 意義 |
| --- | --- |
| 400 | 輸入驗證失敗，`errors` 以欄位名稱為鍵 |
| 401 | 沒有登入 |
| 403 | 已登入，但不允許這個操作 |
| 404 | 不存在，或不在自己的資料範圍 |
| 409 | 與目前狀態或商業規則衝突 |
| 412 | 版本過期 |
| 428 | 沒有帶版本 |
| 429 | 請求太頻繁（預定，`add-login`） |

- 修改與狀態轉換要帶 `If-Match`，成功時回傳更新後的資料與 `ETag`，不回 204。
- 列表一律分頁，回傳 `items`、`page`、`pageSize`、`totalCount`。
- 識別碼使用 `Guid`。列舉在 JSON 中為 camelCase 字串。
- 日期與時間依 ADR-0005。
- 模組之間以 ID 參照，不使用對方的實體。
- 可調整的規則（天數上限等）放在 `appsettings.json` 的 `Loans` 區段，以 Options 讀取並在啟動時驗證。
