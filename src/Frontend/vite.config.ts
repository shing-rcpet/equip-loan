import react from '@vitejs/plugin-react'
import { defineConfig } from 'vitest/config'

const backend = 'http://localhost:5080'

export default defineConfig({
  plugins: [react()],
  server: {
    proxy: { '/api': backend, '/health': backend },
  },
  test: { environment: 'jsdom' },
})
