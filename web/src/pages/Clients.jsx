import React, { useEffect, useState } from 'react'
import api from '../api'

export default function Clients() {
  const [clients, setClients] = useState([])
  const [search, setSearch] = useState('')
  const [filterType, setFilterType] = useState('')
  const [showClientModal, setShowClientModal] = useState(false)
  const [showPointModal, setShowPointModal] = useState(false)
  const [clientForm, setClientForm] = useState({ nom: '', telephone: '', adresse: '', ville: 'Lomé', quartier: '' })
  const [pointForm, setPointForm] = useState({ client_id: '', nom: '', type_point: 'bar', latitude: '6.1421', longitude: '1.2198' })

  async function load() {
    const res = await api.get('/admin/clients')
    setClients(res.data)
    if (res.data.length && !pointForm.client_id) {
      setPointForm(f => ({ ...f, client_id: res.data[0].id }))
    }
  }

  useEffect(() => { load() }, [])

  async function handleCreateClient(e) {
    e.preventDefault()
    await api.post('/admin/clients', clientForm)
    setClientForm({ nom: '', telephone: '', adresse: '', ville: 'Lomé', quartier: '' })
    setShowClientModal(false)
    load()
  }

  async function handleCreatePoint(e) {
    e.preventDefault()
    await api.post('/admin/points-vente', {
      ...pointForm,
      client_id: Number(pointForm.client_id),
      latitude: Number(pointForm.latitude),
      longitude: Number(pointForm.longitude),
    })
    setPointForm({ client_id: clients[0]?.id || '', nom: '', type_point: 'bar', latitude: '6.1421', longitude: '1.2198' })
    setShowPointModal(false)
    load()
  }

  async function handleDelete(id) {
    if (!confirm('Supprimer ce client et ses points de dépôt ?')) return
    await api.delete(`/admin/clients/${id}`)
    load()
  }

  const rows = []
  clients.forEach((c) => {
    if (!c.points_vente || c.points_vente.length === 0) {
      rows.push({ client: c, point: null })
    } else {
      c.points_vente.forEach((p) => rows.push({ client: c, point: p }))
    }
  })

  const filtered = rows.filter(({ client, point }) => {
    const text = `${client.nom} ${client.telephone} ${client.adresse} ${point?.nom || ''}`.toLowerCase()
    const matchSearch = text.includes(search.toLowerCase())
    const matchType = !filterType || point?.type_point === filterType
    return matchSearch && matchType
  })

  return (
    <div className="flex flex-col gap-6">
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
          <h1 className="font-headline text-headline-lg text-light-on-surface">Clients & Points de Dépôt</h1>
          <p className="font-body text-body-md text-light-on-surface-variant">
            Répertoire des partenaires commerciaux, établissements associés et coordonnées GPS.
          </p>
        </div>
        <div className="flex flex-wrap items-center gap-3">
          <button
            onClick={() => setShowClientModal(true)}
            className="inline-flex items-center gap-2 px-4 py-2.5 rounded-lg bg-light-surface-container-lowest text-light-on-surface border border-light-outline-variant font-label text-label-lg hover:bg-light-surface-container-low"
          >
            <span className="material-symbols-outlined text-title-lg">person_add</span>
            Ajouter un client
          </button>
          <button
            onClick={() => setShowPointModal(true)}
            className="inline-flex items-center gap-2 px-4 py-2.5 rounded-lg bg-indigo-bright text-light-on-primary font-label text-label-lg shadow-sm hover:bg-indigo-deep"
          >
            <span className="material-symbols-outlined text-title-lg">add_location_alt</span>
            Ajouter un point de dépôt
          </button>
        </div>
      </div>

      <section className="bg-light-surface-container-lowest rounded-xl border border-light-outline-variant p-4 shadow-sm flex flex-wrap items-center justify-between gap-4">
        <div className="flex flex-wrap items-center gap-3 flex-1">
          <input
            type="search"
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            placeholder="Rechercher un client, téléphone ou point..."
            className="w-full sm:w-64 rounded-lg border border-light-outline-variant bg-light-surface px-3.5 py-2 font-body text-body-md text-light-on-surface focus:border-indigo-bright focus:outline-none"
          />
          <select
            value={filterType}
            onChange={(e) => setFilterType(e.target.value)}
            className="rounded-lg border border-light-outline-variant bg-light-surface px-3.5 py-2 font-body text-body-md text-light-on-surface"
          >
            <option value="">Type de point : Tous</option>
            <option value="bar">Bar</option>
            <option value="restaurant">Restaurant</option>
            <option value="cafette">Cafette</option>
          </select>
        </div>
        <span className="font-body text-body-sm text-light-on-surface-variant tabular-nums">
          {clients.length} clients · {rows.filter(r => r.point).length} points de dépôt
        </span>
      </section>

      <section className="bg-light-surface-container-lowest rounded-xl border border-light-outline-variant shadow-sm overflow-hidden">
        <div className="overflow-x-auto">
          <table className="w-full text-left border-collapse">
            <thead className="bg-light-surface-container-low border-b border-light-outline-variant">
              <tr>
                <th className="px-4 py-3 font-label text-label-md text-light-on-surface-variant">Client</th>
                <th className="px-4 py-3 font-label text-label-md text-light-on-surface-variant">Téléphone</th>
                <th className="px-4 py-3 font-label text-label-md text-light-on-surface-variant">Adresse / Zone</th>
                <th className="px-4 py-3 font-label text-label-md text-light-on-surface-variant">Point de dépôt associé</th>
                <th className="px-4 py-3 font-label text-label-md text-light-on-surface-variant">Type</th>
                <th className="px-4 py-3 font-label text-label-md text-light-on-surface-variant">Coordonnées GPS</th>
                <th className="px-4 py-3 font-label text-label-md text-light-on-surface-variant">Actions</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-light-outline-variant">
              {filtered.map(({ client, point }, idx) => (
                <tr key={`${client.id}-${point?.id || 'none'}-${idx}`} className="hover:bg-light-surface-container-low">
                  <td className="px-4 py-3.5 font-body text-body-md font-semibold">{client.nom}</td>
                  <td className="px-4 py-3.5 font-mono text-mono-sm text-light-on-surface-variant tabular-nums">{client.telephone}</td>
                  <td className="px-4 py-3.5 font-body text-body-md text-light-on-surface-variant">
                    {client.adresse}{client.quartier ? `, ${client.quartier}` : ''}
                  </td>
                  <td className="px-4 py-3.5 font-body text-body-md font-semibold">
                    {point ? point.nom : <span className="text-light-outline">—</span>}
                  </td>
                  <td className="px-4 py-3.5">
                    {point ? (
                      <span className={`inline-flex items-center px-2.5 py-1 rounded-full font-label text-label-sm ${
                        point.type_point === 'bar'
                          ? 'bg-light-primary-container text-light-on-primary-container'
                          : point.type_point === 'restaurant'
                          ? 'bg-light-secondary-container text-light-on-secondary-container'
                          : 'bg-light-tertiary-container text-light-on-tertiary-container'
                      }`}>
                        {point.type_point}
                      </span>
                    ) : '—'}
                  </td>
                  <td className="px-4 py-3.5 font-mono text-mono-sm text-indigo-deep tabular-nums">
                    {point ? `${point.latitude.toFixed(4)}° N, ${point.longitude.toFixed(4)}° E` : '—'}
                  </td>
                  <td className="px-4 py-3.5">
                    {idx === 0 || filtered[idx - 1].client.id !== client.id ? (
                      <button onClick={() => handleDelete(client.id)} className="text-label-sm font-label text-light-error hover:underline">
                        Supprimer
                      </button>
                    ) : null}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </section>

      {showClientModal && (
        <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-black/40">
          <div className="bg-light-surface-container-lowest rounded-xl border border-light-outline-variant shadow-xl w-full max-w-md">
            <header className="flex items-start justify-between px-6 py-4 border-b border-light-outline-variant">
              <h2 className="font-title text-title-lg text-light-on-surface">Ajouter un client</h2>
              <button onClick={() => setShowClientModal(false)} className="w-8 h-8 rounded-lg flex items-center justify-center hover:bg-light-surface-container-low">
                <span className="material-symbols-outlined">close</span>
              </button>
            </header>
            <form onSubmit={handleCreateClient} className="p-6 flex flex-col gap-4">
              <input className="rounded-lg border border-light-outline-variant px-3.5 py-2 text-body-md" placeholder="Nom du client" required value={clientForm.nom} onChange={e => setClientForm({...clientForm, nom: e.target.value})} />
              <input className="rounded-lg border border-light-outline-variant px-3.5 py-2 text-body-md" placeholder="Téléphone" required value={clientForm.telephone} onChange={e => setClientForm({...clientForm, telephone: e.target.value})} />
              <input className="rounded-lg border border-light-outline-variant px-3.5 py-2 text-body-md" placeholder="Adresse" required value={clientForm.adresse} onChange={e => setClientForm({...clientForm, adresse: e.target.value})} />
              <div className="grid grid-cols-2 gap-4">
                <input className="rounded-lg border border-light-outline-variant px-3.5 py-2 text-body-md" placeholder="Ville" value={clientForm.ville} onChange={e => setClientForm({...clientForm, ville: e.target.value})} />
                <input className="rounded-lg border border-light-outline-variant px-3.5 py-2 text-body-md" placeholder="Quartier" value={clientForm.quartier} onChange={e => setClientForm({...clientForm, quartier: e.target.value})} />
              </div>
              <footer className="pt-4 border-t border-light-outline-variant flex justify-end gap-3">
                <button type="button" onClick={() => setShowClientModal(false)} className="px-4 py-2 rounded-lg border border-light-outline-variant font-label text-label-lg">Annuler</button>
                <button type="submit" className="px-4 py-2 rounded-lg bg-indigo-bright text-white font-label text-label-lg hover:bg-indigo-deep">Enregistrer</button>
              </footer>
            </form>
          </div>
        </div>
      )}

      {showPointModal && (
        <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-black/40">
          <div className="bg-light-surface-container-lowest rounded-xl border border-light-outline-variant shadow-xl w-full max-w-lg">
            <header className="flex items-start justify-between px-6 py-4 border-b border-light-outline-variant">
              <div>
                <h2 className="font-title text-title-lg text-light-on-surface">Ajouter un point de dépôt</h2>
                <p className="font-body text-body-sm text-light-on-surface-variant">Associez un établissement et ses coordonnées GPS exactes.</p>
              </div>
              <button onClick={() => setShowPointModal(false)} className="w-8 h-8 rounded-lg flex items-center justify-center hover:bg-light-surface-container-low">
                <span className="material-symbols-outlined">close</span>
              </button>
            </header>
            <form onSubmit={handleCreatePoint} className="p-6 flex flex-col gap-4">
              <select className="rounded-lg border border-light-outline-variant px-3.5 py-2 text-body-md" value={pointForm.client_id} onChange={e => setPointForm({...pointForm, client_id: e.target.value})} required>
                <option value="">-- Choisir un client --</option>
                {clients.map(c => <option key={c.id} value={c.id}>{c.nom}</option>)}
              </select>
              <input className="rounded-lg border border-light-outline-variant px-3.5 py-2 text-body-md" placeholder="Nom du point de dépôt" required value={pointForm.nom} onChange={e => setPointForm({...pointForm, nom: e.target.value})} />
              <div className="grid grid-cols-2 gap-4">
                <select className="rounded-lg border border-light-outline-variant px-3.5 py-2 text-body-md" value={pointForm.type_point} onChange={e => setPointForm({...pointForm, type_point: e.target.value})}>
                  <option value="bar">Bar</option>
                  <option value="restaurant">Restaurant</option>
                  <option value="cafette">Cafette</option>
                </select>
                <input className="rounded-lg border border-light-outline-variant px-3.5 py-2 text-body-md" placeholder="Latitude" required value={pointForm.latitude} onChange={e => setPointForm({...pointForm, latitude: e.target.value})} />
              </div>
              <input className="rounded-lg border border-light-outline-variant px-3.5 py-2 text-body-md" placeholder="Longitude" required value={pointForm.longitude} onChange={e => setPointForm({...pointForm, longitude: e.target.value})} />
              <footer className="pt-4 border-t border-light-outline-variant flex justify-end gap-3">
                <button type="button" onClick={() => setShowPointModal(false)} className="px-4 py-2 rounded-lg border border-light-outline-variant font-label text-label-lg">Annuler</button>
                <button type="submit" className="px-4 py-2 rounded-lg bg-indigo-bright text-white font-label text-label-lg hover:bg-indigo-deep">Enregistrer le point</button>
              </footer>
            </form>
          </div>
        </div>
      )}
    </div>
  )
}
