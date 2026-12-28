# EquipLoan 設備借用系統

這是一個**範例專案**，示範如何以規格優先的流程，讓 AI Agent 協作開發完整的系統：Claude Code 負責實作，GitHub Copilot 負責審查，人負責核准。

> **目前狀態**：已完成專案骨架、共用基礎與產品定義，尚未實作任何業務功能，也沒有登入畫面。不可直接用於正式環境。

## 系統做什麼

同仁查詢並預約機構共用的設備，由所屬部門的主管核准，管理員登記借出與歸還。角色、規則與 12 個功能的開發順序見 [產品定義](docs/PRODUCT.md)。

## 使用的技術

| 部分 | 技術 |
| --- | --- |
| 後端 | ASP.NET Core（.NET 10）、EF Core |
| 前端 | React、TypeScript、Vite |
| 資料庫 | PostgreSQL 17 |
| 測試 | xUnit、Testcontainers、Vitest、Playwright、axe |
| 規格與契約 | OpenSpec、OpenAPI |

## 在本機啟動

需要 [.NET SDK 10](https://dotnet.microsoft.com/download)、[Node.js 26](https://nodejs.org/)、[PowerShell 7.4 以上](https://learn.microsoft.com/powershell/) 與執行中的 Docker。以下指令都在 PowerShell 7 執行。

1. 取得程式碼：

   ```powershell
   git clone https://github.com/shing-rcpet/equip-loan.git; Set-Location equip-loan
   ```

2. 產生本機的資料庫密碼、啟動資料庫並安裝套件。每個 clone 只執行一次；`$port` 可換成任何沒有使用的埠號：

   ```powershell
   $port = 55441
   if (Test-Path .env) { Write-Error '.env already exists; this clone is already set up.' }
   else {
       $pw = [guid]::NewGuid().ToString('N')
       Set-Content .env @("POSTGRES_PASSWORD=$pw", "POSTGRES_PORT=$port")
       dotnet user-secrets set 'ConnectionStrings:Default' "Host=localhost;Port=$port;Database=app;Username=app;Password=$pw" --project src/Backend/EquipLoan.Web
       docker compose up -d --wait
       pwsh scripts/setup.ps1
   }
   ```

3. 啟動後端，資料表會自動建立：

   ```powershell
   dotnet run --project src/Backend/EquipLoan.Web -- --urls http://localhost:5080
   ```

   第一次啟動時，日誌會出現一則查詢 `__EFMigrationsHistory` 失敗的訊息。這是資料庫還沒有資料表的正常現象，看到 `Application started` 就代表成功。

4. 在另一個終端機啟動前端，然後開啟 <http://localhost:5173>：

   ```powershell
   npm run dev --prefix src/Frontend
   ```

密碼只存在本機的 `.env` 與 .NET User Secrets，兩者都不會提交。同一台電腦的多個 clone 共用同一組 User Secrets，後設定的會取代先設定的。

## 驗證

完整驗證包含格式、建置、單元測試、整合測試、前端測試、E2E 與套件弱點掃描。另外需要 OpenSpec CLI：

```powershell
npm install -g @fission-ai/openspec@2.4.2
```

```powershell
pwsh scripts/verify.ps1
```

結果寫在 `artifacts/verify-report.md`。每個 Pull Request 都由 GitHub Actions 執行同一支指令稿。

## 目錄

| 位置 | 內容 |
| --- | --- |
| `docs/` | 產品定義、架構、資安、測試、設計與架構決策（ADR） |
| `openspec/` | 每個功能的規格 |
| `contracts/` | API 契約 |
| `src/Backend/` | 後端，相依方向為 Web → Infrastructure → Application → Core |
| `src/Frontend/` | 前端 |
| `tests/` | 單元、整合與 E2E 測試 |
| `scripts/` | 環境設定與完整驗證 |
| `AGENTS.md`、`.claude/`、`.github/` | Agent 的規則、角色、寫入範圍與 CI |

## 開發流程

每個功能依序為：Issue → 規格與 API 契約 → 人核准 → 後端、前端與測試 → 完整驗證 → 審查 → 人合併 → 規格歸檔。Agent 必須遵守的規則見 [AGENTS.md](AGENTS.md)。

## 授權

本專案採用 [MIT 授權](LICENSE)。`.agents/skills/` 與 `.claude/skills/` 內的 OpenSpec Skill 由 [OpenSpec](https://github.com/Fission-AI/OpenSpec) 產生，同樣採用 MIT 授權。
