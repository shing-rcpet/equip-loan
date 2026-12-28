# ADR-0004：模組切法

- 狀態：已核准
- 日期：2026-12-28
- 決策者：專案負責人

## 背景

第一版有 12 個功能，要能逐一加入，並讓不同的人平行開發。

## 考慮過的方案

1. 每層依技術種類分資料夾（Services、Repositories、Controllers）。
2. 每層依功能分資料夾。
3. 每個功能一個專案。

## 決策

採方案 2。後端維持四層，每層以功能分資料夾；每個模組自帶 EF 設定與端點註冊。

## 影響與後續工作

- 新增模組時，既有的後端檔案只改兩處：`DependencyInjection.cs` 與 `Program.cs` 的註冊。其他文件指明由某個功能擴充的共用基礎（例如 `AuditTrail`、`ApplicationExceptionHandler`）不在此限。
- Repository 用 `context.Set<T>()`，不在 `AppDbContext` 加 `DbSet` 屬性。
- 模組之間以 ID 參照，跨模組的查詢與規則透過對方在 Application 層的介面。
