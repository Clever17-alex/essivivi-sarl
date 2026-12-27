import React, { useEffect, useState } from 'react'
import { Link, useLocation } from 'react-router-dom'

const navItems = [
  { to: '/', label: 'Dashboard', icon: 'dashboard' },
  { to: '/agents', label: 'Agents', icon: 'badge' },
  { to: '/clients', label: 'Clients & Points de dépôt', icon: 'storefront' },
  { to: '/depots', label: 'Dépôts/Ventes', icon: 'receipt_long' },
  { to: '/produits', label: 'Produits', icon: 'local_drink' },
  { to: '/audit', label: "Journal d'audit", icon: 'security' },
]

export default function Layout({ user, onLogout, children }) {
  const location = useLocation()
  const [wsLive, setWsLive] = useState(false)
  const [drawerOpen, setDrawerOpen] = useState(false)

  useEffect(() => {
    const ws = new WebSocket(`ws://${window.location.host}/ws/dashboard`)
    ws.onopen = () => setWsLive(true)
    ws.onclose = () => setWsLive(false)
    return () => ws.close()
  }, [])

  const initials = (user.nom || 'AD')
    .split(' ')
    .map((w) => w[0])
    .join('')
    .slice(0, 2)
    .toUpperCase()

  const currentLabel =
    navItems.find((n) => n.to === location.pathname)?.label || 'Administration'

  return (
    <div className="min-h-screen flex bg-light-surface">
      <aside className="hidden lg:flex lg:flex-col lg:w-64 lg:shrink-0 bg-light-surface-container-lowest border-r border-light-outline-variant justify-between">
        <div className="flex flex-col gap-6 p-5">
          <Link to="/" className="flex items-center gap-3 px-2">
            <div className="w-9 h-9 rounded-lg bg-indigo-deep flex items-center justify-center shrink-0">
              <span className="material-symbols-outlined text-light-on-primary text-title-lg">local_bar</span>
            </div>
            <div>
              <span className="font-headline text-title-md text-indigo-deep block">ESSIVIVI-Sarl</span>
              <span className="font-body text-body-sm text-light-outline block">Admin Distribution</span>
            </div>
          </Link>

          <nav className="flex flex-col gap-1">
            {navItems.map((item) => {
              const active = location.pathname === item.to
              return (
                <Link
                  key={item.to}
                  to={item.to}
                  className={`flex items-center gap-3 px-3 py-2.5 rounded-lg font-label text-label-md transition-colors ${
                    active
                      ? 'bg-light-primary-container text-light-on-primary-container'
                      : 'text-light-on-surface-variant hover:bg-light-surface-container-low hover:text-light-on-surface'
                  }`}
                >
                  <span className={`material-symbols-outlined text-title-lg ${active ? 'filled' : ''}`}>
                    {item.icon}
                  </span>
                  <span>{item.label}</span>
                </Link>
              )
            })}
          </nav>
        </div>

        <div className="p-4 border-t border-light-outline-variant space-y-3">
          <div className="flex items-center gap-2 px-3 py-1.5 rounded-lg bg-light-surface-container-low text-light-on-surface-variant font-body text-body-sm">
            <span className={`w-2 h-2 rounded-full ${wsLive ? 'bg-emerald-accent' : 'bg-amber-warning'}`} />
            {wsLive ? 'Temps réel actif' : 'Temps réel inactif'}
          </div>
          <button
            onClick={onLogout}
            className="w-full flex items-center gap-3 px-3 py-2 rounded-lg text-light-on-surface-variant hover:bg-light-surface-container-low hover:text-light-error font-label text-label-md transition-colors"
          >
            <span className="material-symbols-outlined text-title-lg">logout</span>
            <span>Déconnexion</span>
          </button>
        </div>
      </aside>

      {drawerOpen && (
        <div className="fixed inset-0 z-40 lg:hidden flex">
          <div className="absolute inset-0 bg-black/40" onClick={() => setDrawerOpen(false)} />
          <aside className="relative z-10 w-72 bg-light-surface-container-lowest h-full p-5 flex flex-col gap-6">
            <div className="flex items-center justify-between">
              <span className="font-headline text-title-lg text-indigo-deep">ESSIVIVI-Sarl</span>
              <button onClick={() => setDrawerOpen(false)} className="w-8 h-8 rounded-lg flex items-center justify-center">
                <span className="material-symbols-outlined">close</span>
              </button>
            </div>
            <nav className="flex flex-col gap-1">
              {navItems.map((item) => (
                <Link
                  key={item.to}
                  to={item.to}
                  onClick={() => setDrawerOpen(false)}
                  className="flex items-center gap-3 px-3 py-2.5 rounded-lg text-light-on-surface-variant font-label text-label-md"
                >
                  <span className="material-symbols-outlined text-title-lg">{item.icon}</span>
                  {item.label}
                </Link>
              ))}
            </nav>
          </aside>
        </div>
      )}

      <div className="flex-1 flex flex-col min-w-0">
        <header className="sticky top-0 z-20 bg-light-surface-container-lowest border-b border-light-outline-variant px-6 py-3.5 flex items-center justify-between gap-4">
          <div className="flex items-center gap-3 flex-1 max-w-md">
            <button
              onClick={() => setDrawerOpen(true)}
              className="lg:hidden w-9 h-9 rounded-lg flex items-center justify-center text-light-on-surface-variant hover:bg-light-surface-container-low"
            >
              <span className="material-symbols-outlined text-title-lg">menu</span>
            </button>
            <span className="font-title text-title-md text-light-on-surface hidden sm:block">
              {currentLabel}
            </span>
          </div>

          <div className="flex items-center gap-4">
            <div className="flex items-center gap-3">
              <div className="w-9 h-9 rounded-full bg-indigo-deep text-light-on-primary flex items-center justify-center font-label text-label-md">
                {initials}
              </div>
              <div className="hidden sm:flex flex-col">
                <span className="font-label text-label-md text-light-on-surface">{user.nom}</span>
                <span className="font-body text-body-sm text-indigo-bright">Responsable</span>
              </div>
            </div>
          </div>
        </header>

        <main className="p-6 flex-1 overflow-auto">{children}</main>
      </div>
    </div>
  )
}
