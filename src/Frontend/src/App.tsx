import { BrowserRouter, NavLink, Route, Routes } from 'react-router'

export default function App() {
  return (
    <BrowserRouter>
      <h1>EquipLoan</h1>
      <nav aria-label="主選單">
        <NavLink to="/">首頁</NavLink>
      </nav>
      <main>
        <Routes>
          <Route path="/" element={<p>從主選單選擇功能。</p>} />
        </Routes>
      </main>
    </BrowserRouter>
  )
}
