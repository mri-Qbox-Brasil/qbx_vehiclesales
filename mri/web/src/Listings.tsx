import { useState } from 'react'
import { MriInput } from '@mriqbox/ui-kit'
import { ConfirmButton } from './ConfirmButton'
import { CarIcon } from './icons'
import type { Call, Listing, T } from './nui'

const money = new Intl.NumberFormat('pt-BR')

function Photo({ model }: { model: string }) {
  const [failed, setFailed] = useState(false)
  return (
    <div className="flex h-14 w-24 shrink-0 items-center justify-center overflow-hidden rounded-md bg-muted text-muted-foreground">
      {failed ? <CarIcon /> : <img src={`https://docs.fivem.net/vehicles/${model.toLowerCase()}.webp`} alt="" className="h-full w-full object-contain" onError={() => setFailed(true)} />}
    </div>
  )
}

export function Listings({ listings, t, call }: { listings: Listing[]; t: T; call: Call }) {
  const [search, setSearch] = useState('')
  const needle = search.trim().toLowerCase()
  const shown = listings.filter((l) => `${l.label} ${l.model} ${l.plate} ${l.seller}`.toLowerCase().includes(needle))

  return (
    <div className="mx-auto flex h-full w-full max-w-[920px] flex-col gap-4 p-6">
      <div data-field="search">
        <MriInput value={search} placeholder={t('search')} onChange={(e) => setSearch(e.target.value)} />
      </div>
      <div className="min-h-0 flex-1 overflow-y-auto">
        {shown.length === 0 ? (
          <p className="py-16 text-center text-sm text-muted-foreground">{t(listings.length === 0 ? 'no_listings' : 'no_results')}</p>
        ) : (
          <div className="mri-surface-card divide-y divide-border/30 overflow-hidden rounded-lg border border-border/40 bg-card/40">
            {shown.map((listing) => (
              <div key={listing.id} data-listing={listing.id} className="flex items-center gap-4 px-3 py-3">
                <Photo model={listing.model} />
                <div className="min-w-0 flex-1">
                  <p className="truncate text-sm font-medium">{listing.label}</p>
                  <p className="truncate text-xs text-muted-foreground">
                    {listing.model} · {listing.plate} · {listing.seller || t('unknown_seller')}
                  </p>
                  {listing.description && <p className="truncate text-xs text-muted-foreground">{listing.description}</p>}
                </div>
                <span className="shrink-0 text-sm font-semibold tabular-nums">$ {money.format(listing.price)}</span>
                <div className="flex w-44 shrink-0 justify-end">
                  <ConfirmButton label={t('return')} confirmLabel={t('return_confirm')} onConfirm={() => call('panelReturn', { id: listing.id }, 'returned')} />
                </div>
              </div>
            ))}
          </div>
        )}
      </div>
      <p className="px-3 text-[11px] text-muted-foreground">{t('return_note')}</p>
    </div>
  )
}
