import React, { useEffect, useState } from 'react'
import api from '../api'

export default function Agents() {
  const [agents, setAgents] = useState([])
  const [showForm, setShowForm] = useState(false)
  const [error, setError] = useState('')
  const [form, setForm] = useState({
    nom: '', email: '', password: '', telephone: '', matricule: '', zone_affectee: ''
  })

  async function load() {
    const res = await api.get('/admin/agents')
    setAgents(res.data)
  }

  useEffect(() => { load() }, [])

  async function handleCreate(e) {
    e.preventDefault()
    setError('')
    try {
      await api.post('/admin/agents', form)
      setForm({ nom: '', email: '', password: '', telephone: '', matricule: '', zone_affectee: '' })
      setShowForm(false)
      load()
    } catch (err) {
      setError(err.response?.data?.detail || 'Erreur lors de la création')
    }
  }

  async function toggle(id) {
    await api.patch(`/admin/agents/${id}/toggle`)
    load()
  }

  async function reset2fa(id) {
    await api.post(`/admin/agents/${id}/reset-2fa`)
    load()
  }

  return (
    <div className="flex flex-col gap-6">
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
          <h1 className="font-headline text-headline-lg text-light-on-surface">Gestion des Agents</h1>
          <p className="font-body text-body-md text-light-on-surface-variant">
            Comptes commerciaux, zones affectées et état de sécurité 2FA.
          </p>
        </div>
        <button
          onClick={() => setShowForm(!showForm)}
          className="inline-flex items-center justify-center gap-2 px-4 py-2.5 rounded-lg bg-indigo-bright text-light-on-primary font-label text-label-lg shadow-sm hover:bg-indigo-deep transition-colors"
        >
          <span className="material-symbols-outlined text-title-lg">{showForm ? 'close' : 'person_add'}</span>
          {showForm ? 'Fermer' : 'Ajouter un agent'}
        </button>
      </div>

      {showForm && (
        <form onSubmit={handleCreate} className="bg-light-surface-container-lowest rounded-xl border border-light-outline-variant p-5 shadow-sm grid grid-cols-1 md:grid-cols-3 gap-4">
          {error && <p className="text-light-error text-body-sm md:col-span-3">{error}</p>}
          <input className="rounded-lg border border-light-outline-variant px-3.5 py-2 text-body-md" placeholder="Nom complet" required value={form.nom} onChange={e => setForm({...form, nom: e.target.value})} />
          <input className="rounded-lg border border-light-outline-variant px-3.5 py-2 text-body-md" type="email" placeholder="Email" required value={form.email} onChange={e => setForm({...form, email: e.target.value})} />
          <input className="rounded-lg border border-light-outline-variant px-3.5 py-2 text-body-md" type="password" placeholder="Mot de passe" required value={form.password} onChange={e => setForm({...form, password: e.target.value})} />
          <input className="rounded-lg border border-light-outline-variant px-3.5 py-2 text-body-md" placeholder="Téléphone" value={form.telephone} onChange={e => setForm({...form, telephone: e.target.value})} />
          <input className="rounded-lg border border-light-outline-variant px-3.5 py-2 text-body-md" placeholder="Matricule (AG-003)" required value={form.matricule} onChange={e => setForm({...form, matricule: e.target.value})} />
          <input className="rounded-lg border border-light-outline-variant px-3.5 py-2 text-body-md" placeholder="Zone affectée" required value={form.zone_affectee} onChange={e => setForm({...form, zone_affectee: e.target.value})} />
          <div className="md:col-span-3">
            <button type="submit" className="px-4 py-2.5 rounded-lg bg-indigo-bright text-white font-label text-label-lg hover:bg-indigo-deep">
              Enregistrer l'agent
            </button>
          </div>
        </form>
      )}

      <section className="bg-light-surface-container-lowest rounded-xl border border-light-outline-variant shadow-sm overflow-hidden">
        <div className="overflow-x-auto">
          <table className="w-full text-left border-collapse">
            <thead className="bg-light-surface-container-low border-b border-light-outline-variant">
              <tr>
                <th className="px-4 py-3 font-label text-label-sm text-light-on-surface-variant">Matricule</th>
                <th className="px-4 py-3 font-label text-label-sm text-light-on-surface-variant">Nom</th>
                <th className="px-4 py-3 font-label text-label-sm text-light-on-surface-variant">Email</th>
                <th className="px-4 py-3 font-label text-label-sm text-light-on-surface-variant">Zone</th>
                <th className="px-4 py-3 font-label text-label-sm text-light-on-surface-variant text-right">Ventes</th>
                <th className="px-4 py-3 font-label text-label-sm text-light-on-surface-variant">2FA</th>
                <th className="px-4 py-3 font-label text-label-sm text-light-on-surface-variant">Statut</th>
                <th className="px-4 py-3 font-label text-label-sm text-light-on-surface-variant">Actions</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-light-outline-variant">
              {agents.map(a => (
                <tr key={a.id} className="hover:bg-light-surface-container-low">
                  <td className="px-4 py-3.5 font-mono text-mono-sm text-indigo-deep">{a.matricule}</td>
                  <td className="px-4 py-3.5 font-body text-body-md font-semibold">{a.nom}</td>
                  <td className="px-4 py-3.5 font-body text-body-md text-light-on-surface-variant">{a.email}</td>
                  <td className="px-4 py-3.5 font-body text-body-md text-light-on-surface-variant">{a.zone_affectee}</td>
                  <td className="px-4 py-3.5 font-body text-body-md text-right tabular-nums font-semibold text-emerald-accent">
                    {Math.round(a.total_ventes).toLocaleString('fr-FR')} FCFA
                  </td>
                  <td className="px-4 py-3.5 font-body text-body-sm">
                    {a.twofa_enabled ? '✅ Activée' : '❌ Inactive'}
                  </td>
                  <td className="px-4 py-3.5">
                    <span className={`inline-flex items-center px-2.5 py-1 rounded-full font-label text-label-sm ${
                      a.est_actif
                        ? 'bg-light-secondary-container text-light-on-secondary-container'
                        : 'bg-light-error-container text-light-on-error-container'
                    }`}>
                      {a.est_actif ? 'Actif' : 'Désactivé'}
                    </span>
                  </td>
                  <td className="px-4 py-3.5 space-x-3 font-label text-label-sm">
                    <button onClick={() => toggle(a.id)} className="text-indigo-bright hover:underline">
                      {a.est_actif ? 'Désactiver' : 'Activer'}
                    </button>
                    <button onClick={() => reset2fa(a.id)} className="text-amber-warning hover:underline">
                      Reset 2FA
                    </button>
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
