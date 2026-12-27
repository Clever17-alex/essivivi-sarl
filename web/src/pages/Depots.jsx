import React, { useEffect, useState } from 'react'
import api from '../api'

export default function Depots() {
  const [depots, setDepots] = useState([])
  const [filters, setFilters] = useState({ agent_id: '', client_id: '', date_debut: '', date_fin: '' })

  async function load() {
    const params = {}
    Object.entries(filters).forEach(([k, v]) => { if (v) params[k] = v })
    const res = await api.get('/admin/depots', { params })
    setDepots(res.data)
  }

  useEffect(() => { load() }, [])

  function exportCSV() {
    const rows = [
      ['ID', 'Agent', 'Client', 'Point de vente', 'Montant', 'Quantité', 'Latitude', 'Longitude', 'Date'],
      ...depots.map(d => [
        d.id, d.agent, d.client, d.point_vente,
        d.montant_total, d.quantite_totale, d.latitude, d.longitude, d.date_depot
      ])
    ]
    const csv = rows.map(r => r.join(';')).join('\n')
    const blob = new Blob([csv], { type: 'text/csv;charset=utf-8;' })
    const url = URL.createObjectURL(blob)
    const a = document.createElement('a')
    a.href = url
    a.download = 'depots_essivivi.csv'
    a.click()
    URL.revokeObjectURL(url)
  }

  return (
    <div className="flex flex-col gap-6">
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
          <h1 className="font-headline text-headline-lg text-light-on-surface">Dépôts & Ventes</h1>
          <p className="font-body text-body-md text-light-on-surface-variant">
            Historique complet des dépôts terrain avec lignes de boissons et empreinte GPS.
          </p>
        </div>
        <button
          onClick={exportCSV}
          className="inline-flex items-center gap-2 px-4 py-2.5 rounded-lg bg-light-surface-container-lowest border border-light-outline-variant text-light-on-surface font-label text-label-lg hover:bg-light-surface-container-low"
        >
          <span className="material-symbols-outlined text-title-lg">download</span>
          Exporter CSV
        </button>
      </div>

      <section className="bg-light-surface-container-lowest rounded-xl border border-light-outline-variant p-4 shadow-sm grid grid-cols-1 md:grid-cols-4 gap-3">
        <input className="rounded-lg border border-light-outline-variant px-3.5 py-2 text-body-md" placeholder="ID Agent" value={filters.agent_id} onChange={e => setFilters({...filters, agent_id: e.target.value})} />
        <input className="rounded-lg border border-light-outline-variant px-3.5 py-2 text-body-md" placeholder="ID Client" value={filters.client_id} onChange={e => setFilters({...filters, client_id: e.target.value})} />
        <input className="rounded-lg border border-light-outline-variant px-3.5 py-2 text-body-md" type="date" value={filters.date_debut} onChange={e => setFilters({...filters, date_debut: e.target.value})} />
        <button onClick={load} className="px-4 py-2.5 rounded-lg bg-indigo-bright text-white font-label text-label-lg hover:bg-indigo-deep">
          Filtrer
        </button>
      </section>

      <section className="bg-light-surface-container-lowest rounded-xl border border-light-outline-variant shadow-sm overflow-hidden">
        <div className="overflow-x-auto">
          <table className="w-full text-left border-collapse">
            <thead className="bg-light-surface-container-low border-b border-light-outline-variant">
              <tr>
                <th className="px-4 py-3 font-label text-label-sm text-light-on-surface-variant">#</th>
                <th className="px-4 py-3 font-label text-label-sm text-light-on-surface-variant">Agent</th>
                <th className="px-4 py-3 font-label text-label-sm text-light-on-surface-variant">Client / Point</th>
                <th className="px-4 py-3 font-label text-label-sm text-light-on-surface-variant">Lignes de boissons</th>
                <th className="px-4 py-3 font-label text-label-sm text-light-on-surface-variant text-right">Montant</th>
                <th className="px-4 py-3 font-label text-label-sm text-light-on-surface-variant">GPS</th>
                <th className="px-4 py-3 font-label text-label-sm text-light-on-surface-variant text-right">Date</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-light-outline-variant">
              {depots.map(d => (
                <tr key={d.id} className="hover:bg-light-surface-container-low">
                  <td className="px-4 py-3 font-mono text-mono-sm text-indigo-deep">#{d.id}</td>
                  <td className="px-4 py-3 font-body text-body-sm">{d.agent}</td>
                  <td className="px-4 py-3 font-body text-body-sm">
                    <span className="font-semibold text-light-on-surface">{d.client}</span>
                    <br />
                    <span className="text-body-sm text-light-outline">{d.point_vente}</span>
                  </td>
                  <td className="px-4 py-3 text-body-sm">
                    {d.lignes.map((l, i) => (
                      <div key={i}>{l.quantite} × {l.produit}</div>
                    ))}
                  </td>
                  <td className="px-4 py-3 font-body text-body-sm text-right tabular-nums font-semibold text-emerald-accent">
                    {Math.round(d.montant_total).toLocaleString('fr-FR')} FCFA
                  </td>
                  <td className="px-4 py-3 font-mono text-mono-sm text-light-outline tabular-nums">
                    {d.latitude?.toFixed(3)}, {d.longitude?.toFixed(3)}
                  </td>
                  <td className="px-4 py-3 font-mono text-mono-sm text-light-outline text-right tabular-nums">
                    {new Date(d.date_depot).toLocaleString('fr-FR')}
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
