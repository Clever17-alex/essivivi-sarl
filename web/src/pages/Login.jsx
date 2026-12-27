import React, { useState, useRef } from 'react'
import api from '../api'

export default function Login({ onLogin }) {
  const [email, setEmail] = useState('admin@essivivi.com')
  const [password, setPassword] = useState('admin123')
  const [step, setStep] = useState(1)
  const [twofaToken, setTwofaToken] = useState('')
  const [digits, setDigits] = useState(['', '', '', '', '', ''])
  const [error, setError] = useState('')
  const [loading, setLoading] = useState(false)
  const [showPwd, setShowPwd] = useState(false)
  const inputsRef = useRef([])

  async function handleStep1(e) {
    e.preventDefault()
    setError('')
    setLoading(true)
    try {
      const res = await api.post('/auth/login', { email, password })
      if (res.data.requires_2fa) {
        setTwofaToken(res.data.twofa_token)
        setStep(2)
      } else {
        localStorage.setItem('essivivi_token', res.data.access_token)
        const me = await api.get('/auth/me')
        onLogin(me.data)
      }
    } catch (err) {
      setError(err.response?.data?.detail || 'Identifiants invalides')
    } finally {
      setLoading(false)
    }
  }

  function handleDigitChange(idx, val) {
    const cleaned = val.replace(/[^0-9]/g, '').slice(-1)
    const next = [...digits]
    next[idx] = cleaned
    setDigits(next)
    if (cleaned && idx < 5) inputsRef.current[idx + 1]?.focus()
  }

  function handleDigitKeyDown(idx, e) {
    if (e.key === 'Backspace' && !digits[idx] && idx > 0) {
      inputsRef.current[idx - 1]?.focus()
    }
  }

  async function handleStep2(e) {
    e.preventDefault()
    setError('')
    const code = digits.join('')
    if (code.length !== 6) {
      setError('Entrez les 6 chiffres du code TOTP')
      return
    }
    setLoading(true)
    try {
      const res = await api.post('/auth/verify-2fa', { twofa_token: twofaToken, code })
      localStorage.setItem('essivivi_token', res.data.access_token)
      const me = await api.get('/auth/me')
      onLogin(me.data)
    } catch (err) {
      setError(err.response?.data?.detail || 'Code 2FA invalide')
    } finally {
      setLoading(false)
    }
  }

  return (
    <div className="min-h-screen grid grid-cols-1 lg:grid-cols-12">
      <aside className="lg:col-span-5 bg-indigo-deep text-light-on-primary p-8 lg:p-12 flex flex-col justify-between gap-8">
        <div className="flex items-center gap-3">
          <div className="w-11 h-11 rounded-xl bg-indigo-bright flex items-center justify-center shadow-sm">
            <span className="material-symbols-outlined text-light-on-primary text-headline-md">local_bar</span>
          </div>
          <div>
            <span className="font-headline text-title-lg block">ESSIVIVI-Sarl</span>
            <span className="font-body text-body-sm text-light-primary-container block">
              Distribution & Gestion des Dépôts
            </span>
          </div>
        </div>

        <div className="flex flex-col gap-6 max-w-md">
          <h1 className="font-headline text-display-lg-mobile lg:text-display-lg">
            Pilotage sécurisé de votre réseau de distribution.
          </h1>
          <p className="font-body text-body-lg text-light-primary-container">
            Suivez les tournées de vos agents, contrôlez les encaissements par point de dépôt et auditez chaque opération en temps réel.
          </p>
          <div className="grid grid-cols-3 gap-4 pt-4 border-t border-indigo-bright">
            <div>
              <p className="font-headline text-headline-md tabular-nums">42</p>
              <p className="font-body text-body-sm text-light-primary-container">Agents terrain</p>
            </div>
            <div>
              <p className="font-headline text-headline-md tabular-nums">184</p>
              <p className="font-body text-body-sm text-light-primary-container">Points de dépôt</p>
            </div>
            <div>
              <p className="font-headline text-headline-md tabular-nums">100 %</p>
              <p className="font-body text-body-sm text-light-primary-container">Traçabilité GPS</p>
            </div>
          </div>
        </div>

        <div className="flex items-center gap-2 text-light-primary-container">
          <span className="material-symbols-outlined text-title-md text-emerald-accent">verified_user</span>
          <span className="font-body text-body-sm">Accès protégé par double authentification TOTP (2FA)</span>
        </div>
      </aside>

      <main className="lg:col-span-7 flex items-center justify-center p-6 sm:p-10 lg:p-16 bg-light-surface">
        <div className="w-full max-w-md flex flex-col gap-6">
          <div className="flex items-center justify-between bg-light-surface-container-low p-1 rounded-xl border border-light-outline-variant">
            <button
              type="button"
              onClick={() => setStep(1)}
              className={`flex-1 py-2 px-3 rounded-lg font-label text-label-md transition-colors ${
                step === 1
                  ? 'bg-light-surface-container-lowest text-indigo-deep shadow-sm'
                  : 'text-light-on-surface-variant'
              }`}
            >
              1. Identifiants
            </button>
            <button
              type="button"
              onClick={() => setStep(2)}
              className={`flex-1 py-2 px-3 rounded-lg font-label text-label-md transition-colors ${
                step === 2
                  ? 'bg-light-surface-container-lowest text-indigo-deep shadow-sm'
                  : 'text-light-on-surface-variant'
              }`}
            >
              2. Vérification 2FA
            </button>
          </div>

          <article className="bg-light-surface-container-lowest rounded-xl border border-light-outline-variant p-8 shadow-sm flex flex-col gap-6">
            <header className="flex flex-col gap-2">
              <div className="flex items-center gap-2.5">
                <div className="w-9 h-9 rounded-lg bg-indigo-deep flex items-center justify-center">
                  <span className="material-symbols-outlined text-light-on-primary text-title-lg">local_bar</span>
                </div>
                <span className="font-headline text-title-lg text-indigo-deep">ESSIVIVI-Sarl</span>
              </div>
              <h2 className="font-headline text-headline-lg text-light-on-surface pt-2">
                {step === 1 ? 'Connexion Administrateur' : 'Vérification en deux étapes'}
              </h2>
              <p className="font-body text-body-md text-light-on-surface-variant">
                {step === 1
                  ? 'Entrez vos identifiants Responsable pour accéder au tableau de bord.'
                  : 'Confirmez votre identité avec le code généré par Google Authenticator.'}
              </p>
            </header>

            {error && (
              <div className="p-3 rounded-lg bg-light-error-container text-light-on-error-container text-body-sm border border-light-error/30">
                {error}
              </div>
            )}

            {step === 1 && (
              <form onSubmit={handleStep1} className="flex flex-col gap-5">
                <label className="flex flex-col gap-1.5">
                  <span className="font-label text-label-md text-light-on-surface">Email</span>
                  <div className="relative flex items-center">
                    <span className="material-symbols-outlined absolute left-3 text-light-outline text-title-lg pointer-events-none">mail</span>
                    <input
                      type="email"
                      required
                      value={email}
                      onChange={(e) => setEmail(e.target.value)}
                      className="w-full rounded-lg border border-light-outline-variant bg-light-surface-container-lowest pl-10 pr-3.5 py-2.5 font-body text-body-md text-light-on-surface focus:border-indigo-bright focus:ring-2 focus:ring-light-primary-container focus:outline-none"
                    />
                  </div>
                </label>

                <label className="flex flex-col gap-1.5">
                  <span className="font-label text-label-md text-light-on-surface">Mot de passe</span>
                  <div className="relative flex items-center">
                    <span className="material-symbols-outlined absolute left-3 text-light-outline text-title-lg pointer-events-none">lock</span>
                    <input
                      type={showPwd ? 'text' : 'password'}
                      required
                      value={password}
                      onChange={(e) => setPassword(e.target.value)}
                      className="w-full rounded-lg border border-light-outline-variant bg-light-surface-container-lowest pl-10 pr-10 py-2.5 font-body text-body-md text-light-on-surface focus:border-indigo-bright focus:ring-2 focus:ring-light-primary-container focus:outline-none"
                    />
                    <button
                      type="button"
                      onClick={() => setShowPwd(!showPwd)}
                      className="absolute right-2.5 text-light-outline hover:text-light-on-surface p-1 rounded"
                    >
                      <span className="material-symbols-outlined text-title-md">
                        {showPwd ? 'visibility_off' : 'visibility'}
                      </span>
                    </button>
                  </div>
                </label>

                <button
                  type="submit"
                  disabled={loading}
                  className="w-full inline-flex items-center justify-center gap-2 px-4 py-2.5 rounded-lg bg-indigo-bright text-light-on-primary font-label text-label-lg shadow-sm hover:bg-indigo-deep transition-colors disabled:opacity-60"
                >
                  <span>{loading ? 'Connexion...' : 'Continuer vers la vérification 2FA'}</span>
                  <span className="material-symbols-outlined text-title-md">arrow_forward</span>
                </button>
              </form>
            )}

            {step === 2 && (
              <form onSubmit={handleStep2} className="flex flex-col gap-5">
                <div className="flex items-center justify-between gap-3 p-3.5 rounded-xl bg-light-surface-container-low border border-light-outline-variant">
                  <div className="flex items-center gap-3">
                    <div className="w-9 h-9 rounded-lg bg-light-secondary-container text-light-on-secondary-container flex items-center justify-center">
                      <span className="material-symbols-outlined text-title-lg">shield_lock</span>
                    </div>
                    <div>
                      <p className="font-label text-label-md text-light-on-surface">Google Authenticator</p>
                      <p className="font-body text-body-sm text-light-on-surface-variant">Code TOTP à 6 chiffres</p>
                    </div>
                  </div>
                  <span className="inline-flex items-center gap-1.5 px-2.5 py-1 rounded-full bg-light-secondary-container text-light-on-secondary-container font-label text-label-sm">
                    <span className="w-1.5 h-1.5 rounded-full bg-emerald-accent" />
                    2FA Requis
                  </span>
                </div>

                <div className="flex flex-col gap-2">
                  <label className="font-label text-label-md text-light-on-surface">
                    Code de vérification (6 chiffres)
                  </label>
                  <div className="grid grid-cols-6 gap-2.5">
                    {digits.map((d, i) => (
                      <input
                        key={i}
                        ref={(el) => (inputsRef.current[i] = el)}
                        type="text"
                        inputMode="numeric"
                        maxLength={1}
                        value={d}
                        onChange={(e) => handleDigitChange(i, e.target.value)}
                        onKeyDown={(e) => handleDigitKeyDown(i, e)}
                        className="h-12 text-center rounded-lg border border-light-outline-variant bg-light-surface-container-lowest font-mono text-title-lg text-light-on-surface tabular-nums focus:border-indigo-bright focus:ring-2 focus:ring-light-primary-container focus:outline-none"
                      />
                    ))}
                  </div>
                  <p className="font-body text-body-sm text-light-on-surface-variant">
                    Ouvrez Google Authenticator sur votre appareil et saisissez le code temporaire.
                  </p>
                </div>

                <div className="flex flex-col gap-3">
                  <button
                    type="submit"
                    disabled={loading}
                    className="w-full inline-flex items-center justify-center gap-2 px-4 py-2.5 rounded-lg bg-indigo-bright text-light-on-primary font-label text-label-lg shadow-sm hover:bg-indigo-deep transition-colors disabled:opacity-60"
                  >
                    <span className="material-symbols-outlined text-title-md">check_circle</span>
                    <span>{loading ? 'Vérification...' : 'Vérifier le code'}</span>
                  </button>
                  <button
                    type="button"
                    onClick={() => setStep(1)}
                    className="w-full inline-flex items-center justify-center gap-1.5 px-4 py-2 rounded-lg text-light-on-surface-variant hover:bg-light-surface-container-low font-label text-label-md transition-colors"
                  >
                    <span className="material-symbols-outlined text-title-md">arrow_back</span>
                    Retour aux identifiants
                  </button>
                </div>
              </form>
            )}
          </article>

          <p className="text-center font-body text-body-sm text-light-outline">
            ESSIVIVI-Sarl · Portail d'administration interne v2.4
          </p>
        </div>
      </main>
    </div>
  )
}
