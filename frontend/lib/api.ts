import { apiBase } from '@/lib/origin'
import {
  ActivityResponse,
  GuardrailCreate,
  GuardrailPolicy,
  GuardrailUpdate,
  Group,
  GroupMember,
  LLMConfig,
  LLMConfigUpdate,
  Metrics,
  NetworkPolicy,
  PoolResponse,
  SandboxOutputResponse,
  Session,
  SessionListResponse,
  SpawnRequest,
  SpawnResponse,
  TokenUsage,
  User,
  UserOverview,
  UserRecord,
  VirtualKey,
  VirtualKeyCreated,
  VirtualKeyUpdate,
} from '@/types'

function getToken(): string | null {
  if (typeof window === 'undefined') return null
  return localStorage.getItem('auth_token')
}

function authHeaders(): HeadersInit {
  const token = getToken()
  return token ? { Authorization: `Bearer ${token}` } : {}
}

async function apiFetch(url: string, init: RequestInit = {}): Promise<Response> {
  return fetch(url, {
    ...init,
    headers: {
      ...authHeaders(),
      ...(init.headers ?? {}),
    },
  })
}

// ── Pool & Metrics ──────────────────────────────────────────────────────────

export async function fetchPool(): Promise<PoolResponse> {
  const res = await apiFetch(`${apiBase()}/api/pool`)
  if (!res.ok) throw new Error('Failed to fetch pool')
  return res.json()
}

export async function fetchMetrics(): Promise<Metrics> {
  const res = await apiFetch(`${apiBase()}/api/metrics`)
  if (!res.ok) throw new Error('Failed to fetch metrics')
  return res.json()
}

// ── Activity & Events ───────────────────────────────────────────────────────

export async function fetchActivity(): Promise<ActivityResponse> {
  const res = await apiFetch(`${apiBase()}/api/activity`)
  if (!res.ok) throw new Error('Failed to fetch activity')
  return res.json()
}

export async function fetchSandboxOutput(sandboxId: string): Promise<SandboxOutputResponse> {
  const res = await apiFetch(`${apiBase()}/api/sandboxes/${sandboxId}/output`)
  if (!res.ok) throw new Error('Failed to fetch output')
  return res.json()
}

// ── Spawn ───────────────────────────────────────────────────────────────────

export async function spawnSandbox(body: SpawnRequest): Promise<SpawnResponse> {
  const res = await apiFetch(`${apiBase()}/api/spawn`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(body),
  })
  if (!res.ok) {
    const err = await res.json().catch(() => ({}))
    throw new Error((err as { detail?: string }).detail ?? 'Failed to spawn sandbox')
  }
  return res.json()
}

// ── Session log streaming ────────────────────────────────────────────────────

export function sessionLogsStreamUrl(sandboxId: string, token: string): string {
  return `${apiBase()}/api/sessions/${sandboxId}/logs/stream?token=${encodeURIComponent(token)}`
}

// ── Sessions ────────────────────────────────────────────────────────────────

export async function createSession(): Promise<Session> {
  const res = await apiFetch(`${apiBase()}/api/sessions`, { method: 'POST' })
  if (!res.ok) {
    const err = await res.json().catch(() => ({}))
    throw new Error((err as { detail?: string }).detail ?? 'Failed to create session')
  }
  return res.json()
}

export async function fetchSessions(): Promise<SessionListResponse> {
  const res = await apiFetch(`${apiBase()}/api/sessions`)
  if (!res.ok) throw new Error('Failed to fetch sessions')
  return res.json()
}

export async function terminateSession(sandboxId: string): Promise<void> {
  await apiFetch(`${apiBase()}/api/sessions/${sandboxId}`, { method: 'DELETE' })
}


// ── Current user ────────────────────────────────────────────────────────────

export async function fetchMyPolicy(): Promise<NetworkPolicy> {
  const res = await apiFetch(`${apiBase()}/api/me/policy`)
  if (!res.ok) throw new Error('Failed to fetch network policy')
  return res.json()
}

// ── Admin: Users ────────────────────────────────────────────────────────────

export async function fetchUsers(): Promise<UserRecord[]> {
  const res = await apiFetch(`${apiBase()}/api/users`)
  if (!res.ok) throw new Error('Failed to fetch users')
  return res.json()
}

export async function createUser(email: string, password: string, role: string, sandbox_role?: string | null): Promise<UserRecord> {
  const res = await apiFetch(`${apiBase()}/api/users`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ email, password, role, sandbox_role: sandbox_role ?? null }),
  })
  if (!res.ok) {
    const err = await res.json().catch(() => ({}))
    throw new Error((err as { detail?: string }).detail ?? 'Failed to create user')
  }
  return res.json()
}

export async function patchUser(id: string, data: { role?: string; is_active?: boolean; sandbox_role?: string | null; token_limit?: number | null; token_limit_window_minutes?: number | null }): Promise<UserRecord> {
  const res = await apiFetch(`${apiBase()}/api/users/${id}`, {
    method: 'PATCH',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(data),
  })
  if (!res.ok) throw new Error('Failed to update user')
  return res.json()
}

export async function deleteUser(id: string): Promise<void> {
  await apiFetch(`${apiBase()}/api/users/${id}`, { method: 'DELETE' })
}

export async function fetchUserOverview(id: string): Promise<UserOverview> {
  const res = await apiFetch(`${apiBase()}/api/users/${id}/overview`)
  if (!res.ok) throw new Error('Failed to fetch user overview')
  return res.json()
}

export async function fetchUserGuardrails(id: string): Promise<string[]> {
  const res = await apiFetch(`${apiBase()}/api/users/${id}/guardrails`)
  if (!res.ok) throw new Error('Failed to fetch user guardrails')
  return res.json()
}

export async function setUserGuardrails(id: string, policyIds: string[]): Promise<string[]> {
  const res = await apiFetch(`${apiBase()}/api/users/${id}/guardrails`, {
    method: 'PUT',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ policy_ids: policyIds }),
  })
  if (!res.ok) throw new Error('Failed to update user guardrails')
  return res.json()
}

// ── Guardrails ──────────────────────────────────────────────────────────────

export async function fetchGuardrails(): Promise<GuardrailPolicy[]> {
  const res = await apiFetch(`${apiBase()}/api/llmgw/guardrails`)
  if (!res.ok) throw new Error('Failed to fetch guardrails')
  return res.json()
}

export async function createGuardrail(body: GuardrailCreate): Promise<GuardrailPolicy> {
  const res = await apiFetch(`${apiBase()}/api/llmgw/guardrails`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(body),
  })
  if (!res.ok) {
    const err = await res.json().catch(() => ({}))
    throw new Error((err as { detail?: string }).detail ?? 'Failed to create guardrail')
  }
  return res.json()
}

export async function updateGuardrail(id: string, body: GuardrailUpdate): Promise<GuardrailPolicy> {
  const res = await apiFetch(`${apiBase()}/api/llmgw/guardrails/${id}`, {
    method: 'PATCH',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(body),
  })
  if (!res.ok) throw new Error('Failed to update guardrail')
  return res.json()
}

export async function deleteGuardrail(id: string): Promise<void> {
  const res = await apiFetch(`${apiBase()}/api/llmgw/guardrails/${id}`, { method: 'DELETE' })
  if (!res.ok && res.status !== 204) throw new Error('Failed to delete guardrail')
}

export async function fetchKeyGuardrails(keyId: string): Promise<string[]> {
  const res = await apiFetch(`${apiBase()}/api/llmgw/keys/${keyId}/guardrails`)
  if (!res.ok) throw new Error('Failed to fetch key guardrails')
  return res.json()
}

export async function setKeyGuardrails(keyId: string, policyIds: string[]): Promise<string[]> {
  const res = await apiFetch(`${apiBase()}/api/llmgw/keys/${keyId}/guardrails`, {
    method: 'PUT',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ policy_ids: policyIds }),
  })
  if (!res.ok) throw new Error('Failed to update key guardrails')
  return res.json()
}

// ── Admin: Groups ───────────────────────────────────────────────────────────

export async function fetchGroups(): Promise<Group[]> {
  const res = await apiFetch(`${apiBase()}/api/groups`)
  if (!res.ok) throw new Error('Failed to fetch groups')
  return res.json()
}

export async function createGroup(name: string, description: string, network_policy: NetworkPolicy): Promise<Group> {
  const res = await apiFetch(`${apiBase()}/api/groups`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ name, description, network_policy }),
  })
  if (!res.ok) {
    const err = await res.json().catch(() => ({}))
    throw new Error((err as { detail?: string }).detail ?? 'Failed to create group')
  }
  return res.json()
}

export async function updateGroup(id: string, data: { name?: string; description?: string }): Promise<Group> {
  const res = await apiFetch(`${apiBase()}/api/groups/${id}`, {
    method: 'PUT',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(data),
  })
  if (!res.ok) throw new Error('Failed to update group')
  return res.json()
}

export async function deleteGroup(id: string): Promise<void> {
  await apiFetch(`${apiBase()}/api/groups/${id}`, { method: 'DELETE' })
}

export async function fetchGroupMembers(groupId: string): Promise<GroupMember[]> {
  const res = await apiFetch(`${apiBase()}/api/groups/${groupId}/members`)
  if (!res.ok) throw new Error('Failed to fetch group members')
  return res.json()
}

export async function addGroupMember(groupId: string, userId: string): Promise<void> {
  const res = await apiFetch(`${apiBase()}/api/groups/${groupId}/members`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ user_id: userId }),
  })
  if (!res.ok) {
    const err = await res.json().catch(() => ({}))
    throw new Error((err as { detail?: string }).detail ?? 'Failed to add member')
  }
}

export async function removeGroupMember(groupId: string, userId: string): Promise<void> {
  await apiFetch(`${apiBase()}/api/groups/${groupId}/members/${userId}`, { method: 'DELETE' })
}

export async function fetchGroupPolicy(groupId: string): Promise<NetworkPolicy> {
  const res = await apiFetch(`${apiBase()}/api/groups/${groupId}/policy`)
  if (!res.ok) throw new Error('Failed to fetch group policy')
  return res.json()
}

export async function updateGroupPolicy(groupId: string, policy: NetworkPolicy): Promise<NetworkPolicy> {
  const res = await apiFetch(`${apiBase()}/api/groups/${groupId}/policy`, {
    method: 'PUT',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(policy),
  })
  if (!res.ok) throw new Error('Failed to update group policy')
  return res.json()
}

// ── LLM Gateway ─────────────────────────────────────────────────────────────

export async function fetchLLMConfig(): Promise<LLMConfig> {
  const res = await apiFetch(`${apiBase()}/api/llmgw/config`)
  if (!res.ok) throw new Error('Failed to fetch LLM config')
  return res.json()
}

export async function updateLLMConfig(body: LLMConfigUpdate): Promise<LLMConfig> {
  const res = await apiFetch(`${apiBase()}/api/llmgw/config`, {
    method: 'PUT',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(body),
  })
  if (!res.ok) {
    const err = await res.json().catch(() => ({}))
    throw new Error((err as { detail?: string }).detail ?? 'Failed to update LLM config')
  }
  return res.json()
}

export async function fetchVirtualKeys(): Promise<VirtualKey[]> {
  const res = await apiFetch(`${apiBase()}/api/llmgw/keys`)
  if (!res.ok) throw new Error('Failed to fetch virtual keys')
  return res.json()
}

export async function createVirtualKey(label: string | null, tokenLimit: number | null = null): Promise<VirtualKeyCreated> {
  const res = await apiFetch(`${apiBase()}/api/llmgw/keys`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ label, token_limit: tokenLimit }),
  })
  if (!res.ok) {
    const err = await res.json().catch(() => ({}))
    throw new Error((err as { detail?: string }).detail ?? 'Failed to create key')
  }
  return res.json()
}

export async function updateVirtualKey(keyId: string, data: VirtualKeyUpdate): Promise<VirtualKey> {
  const res = await apiFetch(`${apiBase()}/api/llmgw/keys/${keyId}`, {
    method: 'PATCH',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(data),
  })
  if (!res.ok) {
    const err = await res.json().catch(() => ({}))
    throw new Error((err as { detail?: string }).detail ?? 'Failed to update key')
  }
  return res.json()
}

/** Permanently deletes the key. Use updateVirtualKey({is_active:false}) to revoke instead. */
export async function deleteVirtualKey(keyId: string): Promise<void> {
  const res = await apiFetch(`${apiBase()}/api/llmgw/keys/${keyId}`, { method: 'DELETE' })
  if (!res.ok && res.status !== 204) throw new Error('Failed to delete key')
}

export async function downloadUsageReport(days: number): Promise<Blob> {
  const res = await apiFetch(`${apiBase()}/api/llmgw/usage/report?days=${days}`)
  if (!res.ok) throw new Error('Failed to generate report')
  return res.blob()
}

export async function fetchTokenUsage(): Promise<TokenUsage[]> {
  const res = await apiFetch(`${apiBase()}/api/llmgw/usage`)
  if (!res.ok) throw new Error('Failed to fetch token usage')
  return res.json()
}
