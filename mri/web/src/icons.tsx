const base = { width: 18, height: 18, viewBox: '0 0 24 24', fill: 'none', stroke: 'currentColor', strokeWidth: 2, strokeLinecap: 'round', strokeLinejoin: 'round' } as const

export const CarIcon = () => (
  <svg {...base}>
    <path d="M5 13l2-6h10l2 6M3 13h18v5H3zM6 18v2M18 18v2M7 15.5h.01M17 15.5h.01" />
  </svg>
)

export const TrashIcon = () => (
  <svg {...base} width={15} height={15}>
    <path d="M4 7h16M9 7V4h6v3M6 7l1 13h10l1-13M10 11v5M14 11v5" />
  </svg>
)

export const GoIcon = () => (
  <svg {...base} width={15} height={15}>
    <path d="M12 21s7-6.2 7-11a7 7 0 10-14 0c0 4.800 7 11 7 11zM12 12a2 2 0 100-4 2 2 0 000 4z" />
  </svg>
)

const pin = (path: string) => `<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"><path d="${path}"/></svg>`

export const SELL_PIN = pin('M12 3v18M17 7H9.500a3 3 0 000 6h5a3 3 0 010 6H6')
export const DELIVERY_PIN = pin('M5 12h14M13 6l6 6-6 6')
