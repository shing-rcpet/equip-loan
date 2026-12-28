import { afterEach, expect, test, vi } from 'vitest'
import { api } from './api'

afterEach(() => vi.unstubAllGlobals())

test('returns the ETag with the data', async () => {
  vi.stubGlobal('fetch', vi.fn().mockResolvedValue(Response.json({ id: 1 }, { headers: { ETag: '"7"' } })))
  expect(await api('/x')).toEqual({ data: { id: 1 }, etag: '"7"' })
})

test('exposes validation messages by field', async () => {
  const problem = Response.json({ errors: { title: ['Required'] } }, { status: 400 })
  vi.stubGlobal('fetch', vi.fn().mockResolvedValue(problem))
  await expect(api('/x')).rejects.toMatchObject({ status: 400, errors: { title: ['Required'] } })
})

test('reports an unreachable server', async () => {
  vi.stubGlobal('fetch', vi.fn().mockRejectedValue(new TypeError('Failed to fetch')))
  await expect(api('/x')).rejects.toMatchObject({ status: 0, message: '無法連線到伺服器，請確認網路後重試。' })
})
