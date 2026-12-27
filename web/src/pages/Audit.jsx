import React, { useEffect, useState } from 'react'
import api from '../api'

export default function Audit() {
  const [audits, setAudits] = useState([])
  const [logs, setLogs] = useState([])

  useEffect(() => {
    api.get('/admin/audit-logs').then(r => setAudits(r.data))
    api.get('/admin/logs-connexion').then(r => setLogs(r.data))
  }, [])

  return (
    <div className="flex flex-col gap-6">
      <div>
        <h1 className="font-headline text-headline-lg text-light-on-surface">Journal d'Audit & Sécurité</h1>
        <p className="font-body text-body-md text-light-on-surface-variant">
          Traçabilité des actions administrateur et historique des connexions.
        </p>
      </div>

      <section className="bg-light-surface-container-lowest rounded-xl border border-light-outline-variant shadow-sm overflow-hidden">
        <div className="p-5 border-b border-light-outline-variant">
          <h2 className="font-title text-title-lg text-light-on-surface">Journal d'audit</h2>
        </div>
        <div className="overflow-x-auto">
          <table className="w-full text-left border-collapse">
            <thead className="bg-light-surface-container-low border-b border-light-outline-variant">
              <tr>
                <th className="px-4 py-3 font-label text-label-sm text-light-on-surface-variant">Date</th>
                <th className="px-4 py-3 font-label text-label-sm text-light-on-surface-variant">Utilisateur</th>
                <th className="px-4 py-3 font-label text-label-sm text-light-on-surface-variant">Action</th>
                <th className="px-4 py-3 font-label text-label-sm text-light-on-surface-variant">Détails</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-light-outline-variant">
              {audits.map(a => (
                <tr key={a.id} className="hover:bg-light-surface-container-low">
                  <td className="px-4 py-3 font-mono text-mono-sm text-light-outline">{new Date(a.date_action).toLocaleString('fr-FR')}</td>
                  <td className="px-4 py-3 font-body text-body-sm">{a.utilisateur}</td>
                  <td className="px-4 py-3 font-label text-label-sm text-indigo-deep">{a.action}</td>
                  <td className="px-4 py-3 font-body text-body-sm text-light-on-surface-variant">{a.details}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </section>

      <section className="bg-light-surface-container-lowest rounded-xl border border-light-outline-variant shadow-sm overflow-hidden">
        <div className="p-5 border-b border-light-outline-variant">
          <h2 className="font-title text-title-lg text-light-on-surface">Logs de connexion</h2>
        </div>
        <div className="overflow-x-auto">
          <table className="w-full text-left border-collapse">
            <thead className="bg-light-surface-container-low border-b border-light-outline-variant">
              <tr>
                <th className="px-4 py-3 font-label text-label-sm text-light-on-surface-variant">Date</th>
                <th className="px-4 py-3 font-label text-label-sm text-light-on-surface-variant">Utilisateur</th>
                <th className="px-4 py-3 font-label text-label-sm text-light-on-surface-variant">IP</th>
                <th className="px-4 py-3 font-label text-label-sm text-light-on-surface-variant">Statut</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-light-outline-variant">
              {logs.map(l => (
                <tr key={l.id} className="hover:bg-light-surface-container-low">
                  <td className="px-4 py-3 font-mono text-mono-sm text-light-outline">{new Date(l.date_connexion).toLocaleString('fr-FR')}</td>
                  <td className="px-4 py-3 font-body text-body-sm">{l.utilisateur}</td>
                  <td className="px-4 py-3 font-mono text-mono-sm">{l.ip_adresse}</td>
                  <td className="px-4 py-3">
                    <span className={`inline-flex items-center px-2.5 py-1 rounded-full font-label text-label-sm ${
                      l.statut === 'succes'
                        ? 'bg-light-secondary-container text-light-on-secondary-container'
                        : 'bg-light-error-container text-light-on-error-container'
                    }`}>
                      {l.statut}
                    </span>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </section>
    </div>
  )
}
