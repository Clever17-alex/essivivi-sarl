import React, { useEffect, useState } from 'react'
import api from '../api'
import {
  ResponsiveContainer, PieChart, Pie, Cell, Tooltip,
  BarChart, Bar, XAxis, YAxis, CartesianGrid,
  LineChart, Line
} from 'recharts'

const COLORS = ['#1E3A8A', '#2563EB', '#10B981', '#F59E0B']

export default function Dashboard() {
  const [data, setData] = useState(null)
  const [topDepots, setTopDepots] = useState([])
  const [search, setSearch] = useState('')

  async function load() {
    const [dash, top] = await Promise.all([
      api.get('/admin/dashboard'),
      api.get('/admin/top-depots'),
    ])
    setData(dash.data)
    setTopDepots(top.data)
  }

  useEffect(() => {
    load()
    const ws = new WebSocket(`ws://${window.location.host}/ws/dashboard`)
    ws.onmessage = () => load()
    return () => ws.close()
  }, [])

  if (!data) {
    return <div className="text-light-on-surface-variant">Chargement du tableau de bord...</div>
  }

  const topPoint = topDepots[0]

  const filteredDepots = data.derniers_depots.filter((d) => {
    if (!search.trim()) return true
    const q = search.toLowerCase()
    return (
      d.client?.toLowerCase().includes(q) ||
      String(d.agent_id).includes(q) ||
      d.adresse?.toLowerCase().includes(q)
    )
  })

  return (
    <div className="flex flex-col gap-6">
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
          <h1 className="font-headline text-headline-lg text-light-on-surface">
            Vue d'ensemble des opérations
          </h1>
          <p className="font-body text-body-md text-light-on-surface-variant">
            Suivi en temps réel des dépôts, ventes et performances agents
          </p>
        </div>
        <div className="flex items-center gap-2">
          <span className="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-full bg-light-secondary-container text-light-on-secondary-container font-label text-label-sm">
            <span className="w-2 h-2 rounded-full bg-emerald-accent" />
            Synchronisation GPS active
          </span>
        </div>
      </div>

      <section className="grid grid-cols-1 sm:grid-cols-2 xl:grid-cols-4 gap-5">
        <article className="bg-light-surface-container-lowest rounded-xl border border-light-outline-variant p-5 shadow-sm flex flex-col justify-between gap-3">
          <header className="flex items-center justify-between gap-3">
            <span className="font-label text-label-md text-light-on-surface-variant">Chiffre d'affaires total</span>
            <div className="w-9 h-9 rounded-lg bg-light-primary-container text-light-on-primary-container flex items-center justify-center">
              <span className="material-symbols-outlined text-title-lg">payments</span>
            </div>
          </header>
          <div>
            <p className="font-headline text-headline-lg text-light-on-surface tabular-nums">
              {Math.round(data.chiffre_affaires).toLocaleString('fr-FR')} FCFA
            </p>
            <p className="font-body text-body-sm text-light-on-secondary-container flex items-center gap-1 mt-1">
              <span className="material-symbols-outlined text-label-md">trending_up</span>
              {data.quantite_totale} unités déposées
            </p>
          </div>
        </article>

        <article className="bg-light-surface-container-lowest rounded-xl border border-light-outline-variant p-5 shadow-sm flex flex-col justify-between gap-3">
          <header className="flex items-center justify-between gap-3">
            <span className="font-label text-label-md text-light-on-surface-variant">Nombre de dépôts</span>
            <div className="w-9 h-9 rounded-lg bg-light-primary-container text-light-on-primary-container flex items-center justify-center">
              <span className="material-symbols-outlined text-title-lg">local_shipping</span>
            </div>
          </header>
          <div>
            <p className="font-headline text-headline-lg text-light-on-surface tabular-nums">
              {data.total_depots.toLocaleString('fr-FR')}
            </p>
            <p className="font-body text-body-sm text-light-on-secondary-container mt-1">
              Transactions validées
            </p>
          </div>
        </article>

        <article className="bg-light-surface-container-lowest rounded-xl border border-light-outline-variant p-5 shadow-sm flex flex-col justify-between gap-3">
          <header className="flex items-center justify-between gap-3">
            <span className="font-label text-label-md text-light-on-surface-variant">Agents actifs</span>
            <div className="w-9 h-9 rounded-lg bg-light-secondary-container text-light-on-secondary-container flex items-center justify-center">
              <span className="material-symbols-outlined text-title-lg">group</span>
            </div>
          </header>
          <div>
            <p className="font-headline text-headline-lg text-light-on-surface tabular-nums">
              {data.total_agents}
            </p>
            <p className="font-body text-body-sm text-light-on-surface-variant mt-1">
              {data.total_clients} clients enregistrés
            </p>
          </div>
        </article>

        <article className="bg-light-surface-container-lowest rounded-xl border border-light-outline-variant p-5 shadow-sm flex flex-col justify-between gap-3">
          <header className="flex items-center justify-between gap-3">
            <span className="font-label text-label-md text-light-on-surface-variant">Point le plus rentable</span>
            <div className="w-9 h-9 rounded-lg bg-light-tertiary-container text-light-on-tertiary-container flex items-center justify-center">
              <span className="material-symbols-outlined text-title-lg">workspace_premium</span>
            </div>
          </header>
          <div>
            <p className="font-headline text-title-lg text-light-on-surface">
              {topPoint ? topPoint.nom : '—'}
            </p>
            <p className="font-body text-body-sm text-light-on-surface-variant tabular-nums mt-1">
              {topPoint ? `${Math.round(topPoint.total).toLocaleString('fr-FR')} FCFA · ${topPoint.client}` : 'Aucun dépôt'}
            </p>
          </div>
        </article>
      </section>

      <section className="grid grid-cols-1 lg:grid-cols-12 gap-5">
        <article className="lg:col-span-4 bg-light-surface-container-lowest rounded-xl border border-light-outline-variant p-5 shadow-sm flex flex-col gap-4">
          <header>
            <h2 className="font-title text-title-md text-light-on-surface">Ventes par catégorie</h2>
            <p className="font-body text-body-sm text-light-on-surface-variant">Répartition du chiffre d'affaires</p>
          </header>
          <div className="h-56">
            <ResponsiveContainer width="100%" height="100%">
              <PieChart>
                <Pie
                  data={data.ventes_par_categorie}
                  dataKey="total"
                  nameKey="categorie"
                  innerRadius={55}
                  outerRadius={85}
                  paddingAngle={3}
                >
                  {data.ventes_par_categorie.map((_, idx) => (
                    <Cell key={idx} fill={COLORS[idx % COLORS.length]} />
                  ))}
                </Pie>
                <Tooltip formatter={(v) => `${Math.round(v).toLocaleString('fr-FR')} FCFA`} />
              </PieChart>
            </ResponsiveContainer>
          </div>
          <div className="grid grid-cols-2 gap-2.5 pt-2 border-t border-light-outline-variant">
            {data.ventes_par_categorie.map((c, idx) => (
              <div key={c.categorie} className="flex items-center gap-2">
                <span className="w-2.5 h-2.5 rounded-full shrink-0" style={{ backgroundColor: COLORS[idx % COLORS.length] }} />
                <span className="font-body text-body-sm text-light-on-surface truncate">{c.categorie}</span>
              </div>
            ))}
          </div>
        </article>

        <article className="lg:col-span-4 bg-light-surface-container-lowest rounded-xl border border-light-outline-variant p-5 shadow-sm flex flex-col gap-4">
          <header>
            <h2 className="font-title text-title-md text-light-on-surface">Performance des agents</h2>
            <p className="font-body text-body-sm text-light-on-surface-variant">Encaissements (FCFA)</p>
          </header>
          <div className="h-56">
            <ResponsiveContainer width="100%" height="100%">
              <BarChart data={data.performance_agents} layout="vertical" margin={{ left: 10, right: 10 }}>
                <CartesianGrid strokeDasharray="3 3" horizontal={false} />
                <XAxis type="number" tick={{ fontSize: 11 }} />
                <YAxis type="category" dataKey="agent" width={80} tick={{ fontSize: 11 }} />
                <Tooltip formatter={(v) => `${Math.round(v).toLocaleString('fr-FR')} FCFA`} />
                <Bar dataKey="total" fill="#2563EB" radius={[0, 6, 6, 0]} />
              </BarChart>
            </ResponsiveContainer>
          </div>
        </article>

        <article className="lg:col-span-4 bg-light-surface-container-lowest rounded-xl border border-light-outline-variant p-5 shadow-sm flex flex-col gap-4">
          <header>
            <h2 className="font-title text-title-md text-light-on-surface">Dépôts dans le temps</h2>
            <p className="font-body text-body-sm text-light-on-surface-variant">7 derniers jours</p>
          </header>
          <div className="h-56">
            <ResponsiveContainer width="100%" height="100%">
              <LineChart data={data.depots_7_jours}>
                <CartesianGrid strokeDasharray="3 3" />
                <XAxis dataKey="date" tick={{ fontSize: 11 }} />
                <YAxis tick={{ fontSize: 11 }} />
                <Tooltip formatter={(v) => `${Math.round(v).toLocaleString('fr-FR')} FCFA`} />
                <Line type="monotone" dataKey="total" stroke="#10B981" strokeWidth={2.5} dot={{ r: 3 }} />
              </LineChart>
            </ResponsiveContainer>
          </div>
        </article>
      </section>

      <section className="grid grid-cols-1 xl:grid-cols-12 gap-5">
        <div className="xl:col-span-8 bg-light-surface-container-lowest rounded-xl border border-light-outline-variant shadow-sm overflow-hidden">
          <div className="p-5 border-b border-light-outline-variant flex flex-col sm:flex-row sm:items-center justify-between gap-3">
            <div>
              <h2 className="font-title text-title-lg text-light-on-surface">Derniers dépôts</h2>
              <p className="font-body text-body-sm text-light-on-surface-variant">
                Transactions terrain validées avec empreinte GPS
              </p>
            </div>
            <input
              type="search"
              value={search}
              onChange={(e) => setSearch(e.target.value)}
              placeholder="Filtrer par client ou agent..."
              className="rounded-lg border border-light-outline-variant bg-light-surface px-3 py-1.5 font-body text-body-sm text-light-on-surface focus:border-indigo-bright focus:outline-none"
            />
          </div>
          <div className="overflow-x-auto">
            <table className="w-full text-left border-collapse">
              <thead className="bg-light-surface-container-low border-b border-light-outline-variant">
                <tr>
                  <th className="px-4 py-3 font-label text-label-sm text-light-on-surface-variant">Agent ID</th>
                  <th className="px-4 py-3 font-label text-label-sm text-light-on-surface-variant">Client</th>
                  <th className="px-4 py-3 font-label text-label-sm text-light-on-surface-variant">Téléphone</th>
                  <th className="px-4 py-3 font-label text-label-sm text-light-on-surface-variant">GPS</th>
                  <th className="px-4 py-3 font-label text-label-sm text-light-on-surface-variant text-right">Qté</th>
                  <th className="px-4 py-3 font-label text-label-sm text-light-on-surface-variant text-right">Montant</th>
                  <th className="px-4 py-3 font-label text-label-sm text-light-on-surface-variant text-right">Heure</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-light-outline-variant">
                {filteredDepots.map((d) => (
                  <tr key={d.id} className="hover:bg-light-surface-container-low">
                    <td className="px-4 py-3 font-mono text-mono-sm text-indigo-deep">AG-{String(d.agent_id).padStart(3, '0')}</td>
                    <td className="px-4 py-3 font-body text-body-sm text-light-on-surface font-semibold">{d.client}</td>
                    <td className="px-4 py-3 font-mono text-mono-sm text-light-on-surface-variant tabular-nums">{d.telephone}</td>
                    <td className="px-4 py-3 font-mono text-mono-sm text-light-outline tabular-nums">
                      {d.latitude?.toFixed(4)}° N, {d.longitude?.toFixed(4)}° E
                    </td>
                    <td className="px-4 py-3 font-body text-body-sm text-light-on-surface text-right tabular-nums">{d.quantite_totale}</td>
                    <td className="px-4 py-3 font-body text-body-sm text-light-on-surface font-semibold text-right tabular-nums">
                      {Math.round(d.montant_total).toLocaleString('fr-FR')} FCFA
                    </td>
                    <td className="px-4 py-3 font-mono text-mono-sm text-light-outline text-right tabular-nums">
                      {new Date(d.heure_depot).toLocaleTimeString('fr-FR', { hour: '2-digit', minute: '2-digit' })}
                    </td>
                  </tr>
                ))}
                {filteredDepots.length === 0 && (
                  <tr>
                    <td colSpan={7} className="px-4 py-6 text-center text-body-sm text-light-on-surface-variant">
                      Aucun dépôt correspondant.
                    </td>
                  </tr>
                )}
              </tbody>
            </table>
          </div>
        </div>

        <aside className="xl:col-span-4 bg-light-surface-container-lowest rounded-xl border border-light-outline-variant p-5 shadow-sm flex flex-col gap-4">
          <header className="flex items-center justify-between gap-2">
            <div>
              <h2 className="font-title text-title-md text-light-on-surface">Top 5 points de dépôt</h2>
              <p className="font-body text-body-sm text-light-on-surface-variant">Les plus rentables</p>
            </div>
          </header>

          <ul className="flex flex-col divide-y divide-light-outline-variant">
            {topDepots.map((p, idx) => (
              <li key={p.point_vente_id} className="py-2.5 flex items-center justify-between gap-2">
                <div>
                  <p className="font-label text-label-md text-light-on-surface">
                    {idx + 1}. {p.nom}
                  </p>
                  <p className="font-body text-body-sm text-light-outline">
                    {p.client} · {p.type_point}
                  </p>
                </div>
                <span className="font-mono text-mono-sm text-indigo-deep tabular-nums">
                  {Math.round(p.total).toLocaleString('fr-FR')} F
                </span>
              </li>
            ))}
            {topDepots.length === 0 && (
              <li className="py-3 text-body-sm text-light-on-surface-variant">Aucun point de dépôt.</li>
            )}
          </ul>
        </aside>
      </section>
    </div>
  )
}
