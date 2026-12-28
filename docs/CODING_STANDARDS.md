# CODING_STANDARDS

程式碼、識別字、註解、日誌與 commit 訊息用英文；畫面文字與郵件用繁體中文（台灣）。後端格式由 `dotnet format` 檢查，前端由 `oxlint` 檢查。

## 命名

| 對象 | 規則 | 例子 |
| --- | --- | --- |
| C# 型別、方法、屬性 | PascalCase | `LoanRequest`、`Approve` |
| C# 參數、區域變數 | camelCase | `startDate` |
| C# 私有欄位 | `_` 加 camelCase | `_database` |
| 非同步方法 | 以 `Async` 結尾 | `SaveChangesAsync` |
| 時間點 | 以 `At` 結尾，`DateTimeOffset` | `ApprovedAt` |
| 日期 | 以 `Date` 結尾，`DateOnly` | `StartDate` |
| React 元件與檔案 | PascalCase | `EquipmentList.tsx` |
| 其他 TypeScript 檔案與函式 | camelCase | `api.ts` |
| API 路徑、change-id | 小寫加連字號 | `/api/loan-requests` |
| 稽核動作 | 小寫 `<資料>.<動作>` | `equipment.disable` |

業務名詞固定用以下英文，不混用同義字：

| 中文 | 英文 |
| --- | --- |
| 設備 | `Equipment` |
| 財產編號 | `AssetNumber` |
| 部門 | `Department` |
| 主管 | `Manager` |
| 職務代理 | `Delegation` |
| 借用人 | `Borrower` |
| 申請 | `LoanRequest` |
| 用途 | `Purpose` |
| 核准人 | `Approver` |
| 借出／歸還 | `CheckOut`／`Return` |
| 逾期 | `Overdue` |

| 申請狀態 | 英文 |
| --- | --- |
| 待核准 | `Pending` |
| 已核准 | `Approved` |
| 已拒絕 | `Rejected` |
| 已取消 | `Cancelled` |
| 已失效 | `Expired` |
| 已借出 | `CheckedOut` |
| 已歸還 | `Returned` |

## 錯誤處理

- 違反商業規則：在 Core 或 Application 丟出 `BusinessRuleException`，由 `ApplicationExceptionHandler` 轉為 409。
- 找不到資料或不在資料範圍：丟出 `EntityNotFoundException`。
- 看得到資料但不允許操作（403）：共用基礎尚無對應的例外，由第一個需要的功能（`add-loan-approval`）加入。
- 資料庫約束違反（財產編號重複、日期重疊）：在 `AppDbContext` 儲存時轉為 `BusinessRuleException`，由第一個需要的功能加入。
- 端點不自行 `try/catch` 這些例外。非預期的例外不攔截，回 500 且不透露細節。
- 不以空的 `catch` 隱藏錯誤。
- 前端以 `ApiError.status` 決定畫面，400 時把 `errors` 顯示在對應欄位。

## 日誌

- 使用 `ILogger<T>` 與具名參數：`logger.LogInformation("Loan request {LoanRequestId} approved", id)`，不串接字串。
- 只記 ID，不記姓名、Email、用途、密碼、Token 與請求內容。
- 層級：`Information` 為重要的業務事件；`Warning` 為已自動處理的異常（例如寄信將重試）；`Error` 為需要人員處理。
- 日誌供排查問題，不取代稽核。

## 非同步與交易

- 所有 I/O 使用 `async`，不使用 `.Result` 與 `.Wait()`。
- `CancellationToken` 從端點一路傳到資料庫。
- 每個服務方法只呼叫一次 `SaveChangesAsync`；資料、稽核與待寄信件在同一次儲存。
- 交易內不呼叫外部服務。寄信依 ADR-0009 由背景工作處理。
- 唯讀查詢使用 `AsNoTracking`，並直接投影成需要的欄位。
