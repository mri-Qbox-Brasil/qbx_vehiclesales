import { useEffect, useState } from 'react'
import { MriButton } from '@mriqbox/ui-kit'

// First click arms it, second one runs; it disarms by itself.
export function ConfirmButton({ label, confirmLabel, onConfirm }: { label: string; confirmLabel: string; onConfirm: () => void }) {
  const [armed, setArmed] = useState(false)
  useEffect(() => {
    if (!armed) return
    const timer = window.setTimeout(() => setArmed(false), 3000)
    return () => window.clearTimeout(timer)
  }, [armed])
  return (
    <MriButton
      size="sm"
      variant={armed ? 'destructive' : 'outline'}
      onClick={() => {
        if (armed) onConfirm()
        setArmed(!armed)
      }}
    >
      {armed ? confirmLabel : label}
    </MriButton>
  )
}
