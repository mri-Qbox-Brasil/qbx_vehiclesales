// The mri_Qadmin iframe has no GetParentResourceName: the resource name comes from the host.
const resource = window.location.hostname.match(/^cfx-nui-(.+)$/)?.[1] ?? 'qbx_vehiclesales'

export async function nui<T>(event: string, data?: unknown): Promise<T> {
  const res = await fetch(`https://${resource}/${event}`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json; charset=UTF-8' },
    body: JSON.stringify(data ?? {}),
  })
  return (await res.json()) as T
}

export interface Position {
  x: number
  y: number
  z: number
  w: number
}

export interface Lot {
  id?: number
  name: string
  sell: Position
  delivery: Position
  spots: Position[]
}

export interface Settings {
  design: string
  useTarget: boolean
  scene: boolean
  blip: boolean
  lots: Lot[]
}

export interface Listing {
  id: number
  price: number
  plate: string
  model: string
  label: string
  seller: string
  description: string
}

export interface Data {
  ok: boolean
  error?: string
  texts?: Record<string, string>
  settings: Settings
  listings: Listing[]
}

export type Part = 'sell' | 'delivery' | 'spots'

export interface Placed {
  ok: boolean
  sell?: Position
  delivery?: Position
  spots?: Position[]
}

export type T = (key: string) => string
export type Call = (event: string, data: unknown, done?: string) => Promise<Data | null>
