import { useEffect, useState } from 'react'
import { cn, MriButton, MriGameMap, MriInput, MriMapEditorLayout, MriMapFocus, MriMapLegend, MriMapMarker, MriMapSelectedCard } from '@mriqbox/ui-kit'
import { ConfirmButton } from './ConfirmButton'
import { FormButtonRow, FormGroup, FormRow } from './Form'
import { DELIVERY_PIN, GoIcon, SELL_PIN, TrashIcon } from './icons'
import { nui, type Call, type Lot, type Part, type Placed, type Position, type T } from './nui'

const goTo = (point: Position) => nui('panelGoTo', { x: point.x, y: point.y, z: point.z }).catch(() => undefined)

function IconButton({ title, destructive, onClick, children }: { title: string; destructive?: boolean; onClick: () => void; children: React.ReactNode }) {
  return (
    <button type="button" title={title} onClick={onClick} className={cn('rounded-md p-2 text-muted-foreground transition-colors hover:bg-muted/60', destructive ? 'hover:text-error' : 'hover:text-foreground')}>
      {children}
    </button>
  )
}

export function Lots({ lots, t, call }: { lots: Lot[]; t: T; call: Call }) {
  const [selected, setSelected] = useState(lots[0]?.id)
  const lot = lots.find((l) => l.id === selected) ?? lots[0]
  const [name, setName] = useState(lot.name)
  const [spot, setSpot] = useState<number | null>(null)
  useEffect(() => setName(lot.name), [lot.id, lot.name])
  useEffect(() => setSpot(null), [lot.id, lot.spots.length])

  const save = (patch: Partial<Lot>) => call('panelSaveLot', { ...lot, ...patch })
  const place = (parts: Part[], existing: Position[]) => nui<Placed>('panelPlace', { parts, existing }).catch(() => ({ ok: false }) as Placed)

  const mark = async (part: 'sell' | 'delivery') => {
    const placed = await place([part], lot.spots)
    if (placed.ok) save({ [part]: placed[part] })
  }
  const addSpots = async () => {
    const placed = await place(['spots'], lot.spots)
    if (placed.ok) save({ spots: [...lot.spots, ...(placed.spots ?? [])] })
  }
  const create = async () => {
    const placed = await place(['sell', 'delivery', 'spots'], [])
    if (!placed.ok) return
    let n = 1
    while (lots.some((l) => l.name.toLowerCase() === `${t('default_name')} ${n}`.toLowerCase())) n++
    const result = await call('panelSaveLot', { name: `${t('default_name')} ${n}`, sell: placed.sell, delivery: placed.delivery, spots: placed.spots })
    if (result) setSelected(result.settings.lots[result.settings.lots.length - 1].id)
  }
  const commitName = () => {
    const text = name.trim()
    if (!text) setName(lot.name)
    else if (text !== lot.name) save({ name: text })
  }

  return (
    <MriMapEditorLayout
      className="h-full"
      list={
        <div className="flex h-full flex-col gap-3 p-4">
          <div className="min-h-0 flex-1 space-y-1 overflow-y-auto">
            {lots.map((l) => (
              <button
                key={l.id}
                type="button"
                data-lot={l.id}
                onClick={() => setSelected(l.id)}
                className={cn('w-full rounded-lg px-3 py-2.5 text-left transition-colors', l.id === lot.id ? 'bg-primary/10 text-primary' : 'hover:bg-muted/40')}
              >
                <p className="truncate text-sm font-medium">{l.name}</p>
                <p className="text-xs text-muted-foreground">
                  {l.spots.length} {t('spots_count')}
                </p>
              </button>
            ))}
          </div>
          <p className="text-[11px] leading-snug text-muted-foreground">{t('lots_note')}</p>
          <MriButton onClick={create} data-test="new-lot">
            {t('new_lot')}
          </MriButton>
          <p className="text-[11px] leading-snug text-muted-foreground">{t('new_lot_note')}</p>
        </div>
      }
      map={
        <MriGameMap
          zoom={5}
          center={lot.sell}
          overlay={
            <>
              <MriMapSelectedCard title={lot.name} subtitle={`${lot.spots.length} ${t('spots_count')}`} goToLabel={t('go_there')} onGoTo={() => goTo(lot.sell)} />
              <MriMapLegend
                items={[
                  { label: t('sell_point'), html: SELL_PIN },
                  { label: t('delivery_point'), html: DELIVERY_PIN },
                ]}
              />
            </>
          }
        >
          <MriMapFocus points={[lot.sell, lot.delivery, ...lot.spots]} zoom={6} />
          {lots.map((l) => (
            <MriMapMarker key={`sell-${l.id}`} position={l.sell} html={SELL_PIN} active={l.id === lot.id} tooltip={l.name} onClick={() => setSelected(l.id)} />
          ))}
          <MriMapMarker position={lot.delivery} html={DELIVERY_PIN} tooltip={t('delivery_point')} />
          {lot.spots.map((point, i) => (
            <MriMapMarker key={i} position={point} size={10} active={spot === i} tooltip={`${t('spot')} ${i + 1}`} onClick={() => setSpot(i)} />
          ))}
        </MriGameMap>
      }
      detail={
        <div className="h-full space-y-5 overflow-y-auto p-4">
          <FormGroup title={t('name')} footer={t('name_footer')}>
            <div className="p-2" data-field="name">
              <MriInput value={name} maxLength={40} onChange={(e) => setName(e.target.value)} onBlur={commitName} onKeyDown={(e) => e.key === 'Enter' && commitName()} />
            </div>
          </FormGroup>

          <FormGroup title={t('points')}>
            {(['sell', 'delivery'] as const).map((part) => (
              <FormRow key={part} label={t(`${part}_point`)} description={t(`${part}_point_note`)}>
                <IconButton title={t('go_there')} onClick={() => goTo(lot[part])}>
                  <GoIcon />
                </IconButton>
                <MriButton size="sm" variant="outline" data-mark={part} onClick={() => mark(part)}>
                  {t('mark')}
                </MriButton>
              </FormRow>
            ))}
          </FormGroup>

          <FormGroup title={`${t('spots')} (${lot.spots.length})`}>
            <FormButtonRow label={t('add_spots')} onClick={addSpots} />
            <div className="max-h-[260px] divide-y divide-border/30 overflow-y-auto">
              {lot.spots.map((point, i) => (
                <div key={i} data-spot={i} className={cn('flex min-h-[40px] items-center px-3', spot === i && 'bg-primary/10')}>
                  <button type="button" className="min-w-0 flex-1 text-left text-sm" onClick={() => setSpot(i)}>
                    {t('spot')} {i + 1}
                  </button>
                  <IconButton title={t('go_there')} onClick={() => goTo(point)}>
                    <GoIcon />
                  </IconButton>
                  {lot.spots.length > 1 && (
                    <IconButton title={t('remove')} destructive onClick={() => save({ spots: lot.spots.filter((_, n) => n !== i) })}>
                      <TrashIcon />
                    </IconButton>
                  )}
                </div>
              ))}
            </div>
          </FormGroup>

          {lots.length > 1 && <ConfirmButton label={t('delete_lot')} confirmLabel={t('delete_confirm')} onConfirm={() => call('panelDeleteLot', { id: lot.id })} />}
        </div>
      }
    />
  )
}
