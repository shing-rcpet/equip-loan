import { defineConfig, devices } from '@playwright/test'

export default defineConfig({
  testDir: './tests',
  outputDir: '../../artifacts/e2e',
  forbidOnly: !!process.env.CI,
  use: {
    baseURL: 'http://localhost:5173',
    screenshot: 'on',
    trace: 'retain-on-failure',
    extraHTTPHeaders: process.env.E2E_TOKEN
      ? { Authorization: `Bearer ${process.env.E2E_TOKEN}` }
      : {},
  },
  projects: [
    { name: 'desktop', use: { ...devices['Desktop Chrome'], viewport: { width: 1440, height: 900 } } },
    { name: 'mobile', use: { ...devices['Desktop Chrome'], viewport: { width: 390, height: 844 } } },
  ],
  webServer: [
    {
      command: 'dotnet run --project ../../src/Backend/EquipLoan.Web --no-launch-profile --urls http://localhost:5080',
      url: 'http://localhost:5080/health',
      env: { ASPNETCORE_ENVIRONMENT: 'Development' },
      timeout: 120_000,
    },
    {
      command: 'npm run dev -- --port 5173 --strictPort',
      cwd: '../../src/Frontend',
      url: 'http://localhost:5173',
    },
  ],
})
