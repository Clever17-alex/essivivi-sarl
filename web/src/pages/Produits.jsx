import React, { useEffect, useState } from 'react'
import api from '../api'

export default function Produits() {
  const [produits, setProduits] = useState([])
  const [categories, setCategories] = useState([])
  const [form, setForm] = useState({ categorie_id: '', nom: '', prix_unitaire: '', stock_actuel: 0 })

  async function load() {
    const [p, c] = await Promise.all([api.get('/admin/produits'), api.get('/admin/categories')])
    setProduits(p.data)
    setCategories(c.data)
    if (c.data.length && !form.categorie_id) {
      setForm(f => ({ ...f, categorie_id: c.data[0].id }))
    }
  }

  useEffect(() => { load() }, [])

  async function handleCreate(e) {
    e.preventDefault()
    await api.post('/admin/produits', {
      ...form,
      categorie_id: Number(form.categorie_id),
      prix_unitaire: Number(form.prix_unitaire),
      stock_actuel: Number(form.stock_actuel),
    })
    setForm({ categorie_id: categories[0]?.id || '', nom: '', prix_unitaire: '', stock_actuel: 0 })
    load()
  }

  return (
    <div className="flex flex-col gap-6">
      <div>
        <h1 className="font-headline text-headline-lg text-light-on-surface">Catalogue de Boissons</h1>
        <p className="font-body text-body-md text-light-on-surface-variant">
          Produits, catégories, prix unitaires et niveaux de stock.
        </p>
      </div>

      <form onSubmit={handleCreate} className="bg-light-surface-container-lowest rounded-xl border border-light-outline-variant p-5 shadow-sm grid grid-cols-1 md:grid-cols-4 gap-3">
        <select className="rounded-lg border border-light-outline-variant px-3.5 py-2 text-body-md" value={form.categorie_id} onChange={e => setForm({...form, categorie_id: e.target.value})}>
          {categories.map(c => <option key={c.id} value={c.id}>{c.nom}</option>)}
        </select>
        <input className="rounded-lg border border-light-outline-variant px-3.5 py-2 text-body-md" placeholder="Nom du produit" required value={form.nom} onChange={e => setForm({...form, nom: e.target.value})} />
        <input className="rounded-lg border border-light-outline-variant px-3.5 py-2 text-body-md" type="number" placeholder="Prix unitaire (FCFA)" required value={form.prix_unitaire} onChange={e => setForm({...form, prix_unitaire: e.target.value})} />
        <button type="submit" className="px-4 py-2.5 rounded-lg bg-indigo-bright text-white font-label text-label-lg hover:bg-indigo-deep">
          Ajouter le produit
        </button>
      </form>

      <section className="bg-light-surface-container-lowest rounded-xl border border-light-outline-variant shadow-sm overflow-hidden">
        <div className="overflow-x-auto">
          <table className="w-full text-left border-collapse">
            <thead className="bg-light-surface-container-low border-b border-light-outline-variant">
              <tr>
                <th className="px-4 py-3 font-label text-label-sm text-light-on-surface-variant">Produit</th>
                <th className="px-4 py-3 font-label text-label-sm text-light-on-surface-variant">Catégorie</th>
                <th className="px-4 py-3 font-label text-label-sm text-light-on-surface-variant text-right">Prix unitaire</th>
                <th className="px-4 py-3 font-label text-label-sm text-light-on-surface-variant text-right">Stock actuel</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-light-outline-variant">
              {produits.map(p => (
                <tr key={p.id} className="hover:bg-light-surface-container-low">
                  <td className="px-4 py-3.5 font-body text-body-md font-semibold">{p.nom}</td>
                  <td className="px-4 py-3.5 font-body text-body-md text-light-on-surface-variant">{p.categorie}</td>
                  <td className="px-4 py-3.5 font-mono text-mono-md text-right tabular-nums">{p.prix_unitaire} FCFA</td>
                  <td className="px-4 py-3.5 font-body text-body-md text-right tabular-nums">{p.stock_actuel}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </section>
    </div>
  )
}
