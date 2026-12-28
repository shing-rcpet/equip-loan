export class ApiError extends Error {
  /** HTTP status, or 0 when the server could not be reached. */
  readonly status: number
  /** Validation messages keyed by field name; empty unless status is 400. */
  readonly errors: Record<string, string[]>

  constructor(status: number, message: string, errors: Record<string, string[]> = {}) {
    super(message)
    this.status = status
    this.errors = errors
  }
}

const messages: Record<number, string> = {
  0: '無法連線到伺服器，請確認網路後重試。',
  400: '輸入內容有誤，請檢查標示的欄位。',
  401: '請先登入。',
  403: '您沒有執行此操作的權限。',
  404: '找不到資料。',
  409: '目前的狀態不允許此操作，請重新載入。',
  412: '資料已被其他人修改，請重新載入。',
}

/** Calls the API. Send `etag` back in If-Match when changing the resource. Every failure is an ApiError. */
export async function api<T>(path: string, init?: RequestInit): Promise<{ data: T; etag: string | null }> {
  let response: Response
  try {
    response = await fetch(path, init)
  } catch {
    throw new ApiError(0, messages[0])
  }

  if (!response.ok) {
    const problem = await response.json().catch(() => null)
    throw new ApiError(response.status, messages[response.status] ?? '系統發生錯誤，請稍後再試。', problem?.errors)
  }
  return { data: (await response.json()) as T, etag: response.headers.get('ETag') }
}
