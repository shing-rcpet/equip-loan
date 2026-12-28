# ADR-0007：帳號與登入

- 狀態：已核准
- 日期：2026-12-28
- 決策者：專案負責人

## 背景

產品決定由系統自建帳號，不串接外部登入。共用基礎目前只有開發用的 JWT。

## 考慮過的方案

1. 自行撰寫密碼雜湊與登入流程。
2. ASP.NET Core Identity，登入後發 JWT 給瀏覽器保存。
3. ASP.NET Core Identity，登入後以 `HttpOnly` Cookie 維持。

## 決策

採方案 3。

- 前端與 API 在同一個網站，Cookie 不需要跨站設定。
- 網頁中的惡意程式碼讀不到 `HttpOnly` Cookie；JWT 放在瀏覽器儲存空間則讀得到，也難以立即撤銷。
- 密碼雜湊、鎖定、一次性 Token 使用框架既有的實作。

## 影響與後續工作

- 變更資料的請求要驗證 Antiforgery Token，前端 `api.ts` 統一帶入。
- 停用帳號與變更角色要在下一個請求生效，所以每個請求都檢查帳號狀態。
- 開發與 E2E 仍使用 `dotnet user-jwts`，只在 Development 環境註冊。目前 E2E 的使用者 `e2e` 與整合測試的任意 ID 都沒有帳號資料，加入帳號檢查後會被拒絕；`add-login` 要在 Development 環境建立固定 ID 的測試帳號，並同步調整 `verify.ps1` 與 `ApiFactory`；`add-departments` 要替測試帳號指定部門。登入流程本身的 E2E 使用真實的登入畫面。
- 正式環境的前端與 API 要由同一個網域提供，部署方式要符合這一點。
