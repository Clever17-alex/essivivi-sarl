import React, { useState, useEffect } from 'react'
import { Routes, Route, Navigate } from 'react-router-dom'
import api from './api'
import Login from './pages/Login'
import Layout from './components/Layout'
import Dashboard from './pages/Dashboard'
import Agents from './pages/Agents'
import Clients from './pages/Clients'
import Depots from './pages/Depots'
import Produits from './pages/Produits'
import Audit from './pages/Audit'

export default function App() {
  const [user, setUser] = useState(null)
  const [loading, setLoading] = useState(true)

  useEffect(() => {
    const token = localStorage.getItem('essivivi_token')
    if (!token) {
      setLoading(false)
      return
    }
    api.get('/auth/me')
      .then((res) => setUser(res.data))
      .catch(() => localStorage.removeItem('essivivi_token'))
      .finally(() => setLoading(false))
  }, [])

  if (loading) {
    return (
      <div className="min-h-screen flex items-center justify-center bg-light-surface text-light-on-surface-variant">
        Chargement...
      </div>
    )
  }

  if (!user) {
    return <Login onLogin={(u) => setUser(u)} />
  }

  if (user.role !== 'admin') {
    return (
      <div className="min-h-screen flex flex-col items-center justify-center gap-4 p-6 bg-light-surface">
        <p className="text-light-error font-label text-label-lg">Accès réservé au responsable.</p>
        <button
          className="px-4 py-2 rounded-lg bg-indigo-bright text-white font-label text-label-md"
          onClick={() => { localStorage.removeItem('essivivi_token'); setUser(null) }}
        >
          Déconnexion
        </button>
      </div>
    )
  }

  const logout = () => {
    localStorage.removeItem('essivivi_token')
    setUser(null)
  }

  return (
    <Layout user={user} onLogout={logout}>
      <Routes>
        <Route path="/" element={<Dashboard />} />
        <Route path="/agents" element={<Agents />} />
        <Route path="/clients" element={<Clients />} />
        <Route path="/depots" element={<Depots />} />
        <Route path="/produits" element={<Produits />} />
        <Route path="/audit" element={<Audit />} />
        <Route path="*" element={<Navigate to="/" replace />} />
      </Routes>
    </Layout>
  )
}
