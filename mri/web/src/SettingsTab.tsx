import { cn, MriSettingToggle } from '@mriqbox/ui-kit'
import { FormGroup } from './Form'
import type { Call, Settings, T } from './nui'

// Miniature of each contract style, with the colours of html/ui.css.
const DESIGNS: Record<string, { sheet: string; line: string; button: string }> = {
  paper: { sheet: '#fdfdfb', line: '#17191c', button: '#1f3a68' },
  parchment: { sheet: '#e3c791', line: '#3b2714', button: '#7a2618' },
  tablet: { sheet: '#ffffff', line: '#6b6b72', button: '#0a63d1' },
}

export function SettingsTab({ settings, t, call }: { settings: Settings; t: T; call: Call }) {
  const save = (patch: Partial<Settings>) => call('panelSave', patch)
  return (
    <div className="mx-auto h-full w-full max-w-[720px] space-y-6 overflow-y-auto p-6">
      <section className="space-y-1.5">
        <h3 className="px-3 text-xs font-medium text-muted-foreground">{t('contract')}</h3>
        <div className="grid grid-cols-3 gap-3">
          {Object.entries(DESIGNS).map(([id, look]) => {
            const active = settings.design === id
            return (
              <button
                key={id}
                type="button"
                data-design={id}
                aria-pressed={active}
                onClick={() => !active && save({ design: id })}
                className={cn('flex flex-col items-center gap-2 rounded-lg border p-3 text-sm transition-colors', active ? 'border-primary bg-primary/10 font-semibold text-primary' : 'border-border/40 hover:bg-muted/40')}
              >
                <div className="flex h-32 w-full flex-col gap-2 rounded-md p-3" style={{ background: look.sheet }}>
                  <div className="mx-auto h-2 w-1/2 rounded-sm" style={{ background: look.line }} />
                  {[90, 70, 80].map((width) => (
                    <div key={width} className="h-1 rounded-sm opacity-60" style={{ background: look.line, width: `${width}%` }} />
                  ))}
                  <div className="ml-auto mt-auto h-4 w-12 rounded-sm" style={{ background: look.button }} />
                </div>
                {t(`design_${id}`)}
              </button>
            )
          })}
        </div>
      </section>

      <FormGroup title={t('game')}>
        <MriSettingToggle label={t('scene')} description={t('scene_note')} checked={settings.scene} onCheckedChange={(scene) => save({ scene })} />
        <MriSettingToggle label={t('use_target')} description={t('use_target_note')} checked={settings.useTarget} onCheckedChange={(useTarget) => save({ useTarget })} />
        <MriSettingToggle label={t('blip')} checked={settings.blip} onCheckedChange={(blip) => save({ blip })} />
      </FormGroup>
    </div>
  )
}
