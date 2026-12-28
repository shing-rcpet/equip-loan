# TESTING

完整驗證為 `pwsh scripts/verify.ps1`，執行前先啟動 Docker。

## 測試分層

| 層 | 位置 | 工具 | 測什麼 |
| --- | --- | --- | --- |
| 單元 | `tests/UnitTests` | xUnit | Core 的狀態轉換與日期規則；分層相依 |
| 整合 | `tests/IntegrationTests` | xUnit、Testcontainers（PostgreSQL 17） | 每個端點的成功、驗證、權限、版本與稽核；契約一致；Migration 齊全 |
| 前端 | `src/Frontend/src/**/*.test.tsx` | Vitest、Testing Library | 載入、空白、錯誤、成功四種狀態；表單錯誤 |
| E2E | `tests/E2ETests` | Playwright、axe | 主要流程；桌面與手機版面；無障礙 |

規則放在能測到它的最內層。E2E 只測主要流程，不重複測每條規則。

整合測試使用真實的 PostgreSQL，不使用 EF Core 的 InMemory 或 SQLite，否則測不到 `xmin`、日期重疊約束與 Migration。

每個功能都要測的情況：

- 成功
- 缺少必填欄位、欄位過長、格式錯誤
- 沒有登入
- 角色不允許
- 不在自己的資料範圍
- 狀態不允許
- 版本過期、沒有帶版本
- 寫入操作有對應的稽核紀錄

與借用有關的功能另外測：

- 日期相鄰（前一筆迄日的隔天為下一筆起日）可以送出，重疊一天則拒絕
- 兩人同時送出重疊的申請，只有一筆成功
- 臺灣時間換日前後
- 核准規則表的每一格，包含不能核准自己的申請

## 命名

- C# 測試：`<情境>_<預期結果>`，例如 `Overlapping_dates_are_rejected`。
- 每個 Scenario 有一個測試案例編號，整個專案不重複。功能順序 1 使用 `TC001` 起、2 使用 `TC101` 起，依此類推。
- 測試以註解或標題標出編號，讓規格能追到測試。

## 測試資料

- 每個測試自行建立資料，並使用不重複的值；不依賴執行順序，也不依賴其他測試留下的資料。
- 不使用真實的人員資料。Email 使用 `example.com`。
- 整合測試以 `ApiFactory.CreateClientFor(userId, role)` 指定使用者。
- 與時間有關的測試以 `FakeTimeProvider` 或傳入日期控制，不使用等待。
- E2E 以開發資料庫執行，資料名稱帶有不重複的後綴。

## 各層通過標準

- `verify.ps1` 結論為 PASS，結束代碼為 0。
- 合併前的完整驗證，不使用 `-SkipE2E` 與 `-SkipIntegration`。
- 規格的每個 Scenario 都有對應的測試。
- axe 沒有 serious 與 critical 的問題。
- 不以略過、刪除或放寬測試的方式通過。測試不穩定時，先找出原因再合併。
- 不設定覆蓋率門檻，以 Scenario 是否都有測試為準。
