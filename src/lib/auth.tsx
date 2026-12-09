import type { Session } from '@supabase/supabase-js'
import { useQueryClient } from '@tanstack/react-query'
import { createContext, useCallback, useContext, useEffect, useState, type ReactNode } from 'react'
import { isConfigured, supabase } from './supabase'
import type { Profile, Role } from './types'

interface AuthState {
  ready: boolean
  session: Session | null
  userId: string | null
  profile: Profile | null
  roles: Role[]
  refresh: () => Promise<void>
  signOut: () => Promise<void>
}

const Ctx = createContext<AuthState>({ ready: false, session: null, userId: null, profile: null, roles: [], refresh: async () => {}, signOut: async () => {} })

export function AuthProvider({ children }: { children: ReactNode }) {
  const qc = useQueryClient()
  const [ready, setReady] = useState(!isConfigured)
  const [session, setSession] = useState<Session | null>(null)
  const [profile, setProfile] = useState<Profile | null>(null)
  const [roles, setRoles] = useState<Role[]>([])

  const load = useCallback(async (s: Session | null) => {
    setSession(s)
    if (!s) { setProfile(null); setRoles([]); setReady(true); return }
    const [p, r] = await Promise.all([
      supabase.from('profiles').select('*').eq('id', s.user.id).maybeSingle(),
      supabase.rpc('my_roles'),
    ])
    setProfile((p.data as Profile) ?? null)
    setRoles(((r.data as string[]) ?? []) as Role[])
    setReady(true)
  }, [])

  useEffect(() => {
    if (!isConfigured) return
    supabase.auth.getSession().then(({ data }) => load(data.session))
    const { data } = supabase.auth.onAuthStateChange((event, s) => {
      if (event === 'SIGNED_IN' || event === 'SIGNED_OUT' || event === 'USER_UPDATED') { load(s); qc.invalidateQueries() }
      else setSession(s)
    })
    return () => data.subscription.unsubscribe()
  }, [load, qc])

  const value: AuthState = {
    ready, session, userId: session?.user.id ?? null, profile, roles,
    refresh: async () => { const { data } = await supabase.auth.getSession(); await load(data.session) },
    signOut: async () => { await supabase.auth.signOut(); qc.clear() },
  }
  return <Ctx.Provider value={value}>{children}</Ctx.Provider>
}

// eslint-disable-next-line react-refresh/only-export-components
export const useAuth = () => useContext(Ctx)
