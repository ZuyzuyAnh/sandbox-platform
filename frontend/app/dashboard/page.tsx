'use client'

import Link from 'next/link'
import { useEffect, useState } from 'react'
import MetricsBar from '@/components/MetricsBar'
import PolicyChangeNotification from '@/components/PolicyChangeNotification'
import PoolGrid from '@/components/PoolGrid'
import SessionsPanel from '@/components/SessionsPanel'
import SpawnPanel from '@/components/SpawnPanel'
import TaskTable from '@/components/TaskTable'
import { useAuth } from '@/contexts/AuthContext'
import { fetchMyPolicy } from '@/lib/api'
import { ROLE_METADATA } from '@/lib/roleMetadata'
import { ThemeToggle } from '@/lib/theme'
import type { NetworkPolicy, SandboxRole } from '@/types'

export default function DashboardPage() {
  const { user, logout } = useAuth()
  const isAdmin = user?.role === 'admin'

  const [policy, setPolicy] = useState<NetworkPolicy | null>(null)
  useEffect(() => {
    if (!isAdmin) fetchMyPolicy().then(setPolicy).catch(() => {})
  }, [isAdmin])

  const roleMeta = user?.sandbox_role ? ROLE_METADATA[user.sandbox_role as SandboxRole] : undefined
  const allowedDomains = policy?.egress.filter(r => r.action === 'allow') ?? []

  return (
    <div className="flex flex-col min-h-screen bg-app">
      <PolicyChangeNotification />

      {/* Topbar */}
      <header className="sticky top-0 z-40 flex items-center justify-between px-6 h-14 bg-app border-b border-line">
        <Link href="/" className="flex items-center gap-2.5 cursor-pointer">
          <span className="w-7 h-7 rounded-lg bg-accent flex items-center justify-center">
            <svg width="14" height="14" viewBox="0 0 18 18" fill="none">
              <path d="M3 13.5L9 3l6 10.5H3z" stroke="rgb(var(--accent-fg))" strokeWidth="1.8" strokeLinejoin="round" />
            </svg>
          </span>
          <span className="text-sm font-semibold font-display tracking-tight">Flezi sandbox</span>
        </Link>

        <div className="flex items-center gap-2">
          {isAdmin && (
            <>
              <Link
                href="/admin/users"
                className="flex items-center gap-1.5 px-3 py-1.5 text-xs font-semibold rounded-lg bg-accent/10 text-accent border border-accent/20 hover:bg-accent/20 transition-colors"
              >
                <svg width="12" height="12" viewBox="0 0 12 12" fill="none">
                  <path d="M2 6h8M6 2v8" stroke="currentColor" strokeWidth="1.4" strokeLinecap="round" />
                  <circle cx="6" cy="6" r="5" stroke="currentColor" strokeWidth="1.2" />
                </svg>
                Admin console
              </Link>
              <div className="w-px h-4 bg-line mx-1" />
            </>
          )}

          {/* Primary action */}
          <SpawnPanel />

          <div className="w-px h-4 bg-line mx-1" />
          <ThemeToggle />
          <span className="text-xs text-fg-subtle hidden sm:block">{user?.email}</span>
          <button
            onClick={logout}
            className="px-3 py-1.5 text-xs font-medium rounded-lg text-fg-subtle hover:text-danger hover:bg-danger/10 transition-colors cursor-pointer"
          >
            Sign out
          </button>
        </div>
      </header>

      {isAdmin ? (
        /* Admin layout */
        <div className="flex flex-col gap-4 px-6 py-4">
          <section className="animate-rise" style={{ animationDelay: '0ms' }}>
            <MetricsBar />
          </section>

          <section className="animate-rise" style={{ animationDelay: '60ms' }}>
            <PoolGrid />
          </section>

          <section className="grid grid-cols-1 lg:grid-cols-5 gap-4 animate-rise" style={{ animationDelay: '120ms' }}>
            <div className="lg:col-span-3 bg-surface rounded-xl border border-line p-4 flex flex-col min-h-[260px] max-h-[480px]">
              <TaskTable onSelect={() => {}} selectedId={null} />
            </div>
            <div className="lg:col-span-2 bg-surface rounded-xl border border-line p-4 flex flex-col min-h-[260px] max-h-[480px]">
              <SessionsPanel />
            </div>
          </section>
        </div>
      ) : (
        /* User layout */
        <section className="flex flex-1 px-6 py-10 items-start justify-center">
          <div className="w-full max-w-2xl flex flex-col gap-6 animate-rise">

            {/* Sandbox environment card */}
            <div className="bg-surface border border-line rounded-2xl p-6 flex flex-col gap-5">
              <div>
                <h2 className="text-sm font-semibold font-display tracking-tight text-fg-muted uppercase tracking-widest mb-3">
                  Your sandbox environment
                </h2>
                {roleMeta ? (
                  <div className="flex flex-col gap-4">
                    <div className="flex items-center gap-2 flex-wrap">
                      <span className={'px-2.5 py-1 rounded-full text-xs font-semibold ' + roleMeta.badgeClass}>
                        {roleMeta.label}
                      </span>
                      <span className="text-sm text-fg-subtle">{roleMeta.description}</span>
                    </div>
                    <div>
                      <p className="text-xs font-medium text-fg-muted mb-2">Available tools</p>
                      <div className="flex flex-wrap gap-1.5">
                        {roleMeta.tools.map(tool => (
                          <span key={tool} className="px-2 py-1 rounded-lg text-xs font-medium bg-raised text-fg-muted border border-line">
                            {tool}
                          </span>
                        ))}
                      </div>
                    </div>
                  </div>
                ) : (
                  <p className="text-sm text-fg-subtle italic">No sandbox role assigned &mdash; contact your administrator.</p>
                )}
              </div>

              <div className="border-t border-line pt-4">
                <p className="text-xs font-medium text-fg-muted mb-2">Network access</p>
                {allowedDomains.length > 0 ? (
                  <div className="flex flex-col gap-1">
                    {allowedDomains.map(r => (
                      <div key={r.target} className="flex items-center gap-2 text-xs text-fg-subtle">
                        <span className="w-1.5 h-1.5 rounded-full bg-ok flex-shrink-0" />
                        <span className="font-mono">{r.target}</span>
                      </div>
                    ))}
                  </div>
                ) : (
                  <p className="text-xs text-fg-subtle italic">All outbound traffic is blocked.</p>
                )}
              </div>
            </div>

            {/* Workspace / sessions card */}
            <div className="bg-surface border border-line rounded-2xl p-6 flex flex-col gap-5">
              <div>
                <h1 className="text-lg font-semibold font-display tracking-tight mb-1">Your workspace</h1>
                <p className="text-sm text-fg-subtle">
                  Spawn a VS Code session with the &quot;New session&quot; button in the top bar.
                </p>
              </div>
              <SessionsPanel />
            </div>
          </div>
        </section>
      )}
    </div>
  )
}
