import { endpoint } from './endpoints'
import { request } from './session'

export const backendServices = [
  { id: 'identity', label: '基础管理服务', path: '/api/v1/identity/health/ready' },
  { id: 'files', label: '文件存储服务', path: '/api/v1/storage/health/ready' },
  { id: 'business', label: '业务服务', path: '/api/v1/system/health/ready' },
] as const

export type Readiness = 'ready' | 'not-ready' | 'unreachable'

export async function checkService(path: string): Promise<Readiness> {
  try {
    const response = await fetch(endpoint(path), { cache: 'no-store', signal: AbortSignal.timeout(8000) })
    if (response.status === 204) return 'ready'
    if (response.status === 503 && response.headers.get('content-type')?.includes('application/problem+json')) {
      const problem = await response.json()
      if (problem?.code === 'service_not_ready') return 'not-ready'
    }
  } catch {
    return 'unreachable'
  }
  return 'unreachable'
}

export const initializationSteps = [
  { label: '内置角色、默认菜单和系统设置', path: '/api/v1/identity/initialization' },
  { label: '默认文件存储', path: '/api/v1/storage/initialization' },
] as const

export function initializeSystemData(path: typeof initializationSteps[number]['path']): Promise<void> {
  return request<void>(path, { method: 'POST', signal: AbortSignal.timeout(20000) })
}
