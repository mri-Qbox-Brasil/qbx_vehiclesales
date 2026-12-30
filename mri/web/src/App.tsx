import { useCallback, useEffect, useRef, useState } from 'react'
import { cn, MriSegmentedTabs, usePluginBridgeGuest } from '@mriqbox/ui-kit'
import { Listings } from './Listings'
import { Lots } from './Lots'
import { SettingsTab } from './SettingsTab'
import { nui, type Call, type Data } from './nui'

export default function App() {
  const bridge = usePluginBridgeGuest()
  const [data, setData] = useState<Data | null>(null)
  const [texts, setTexts] = useState<Record<string, string>>({})
  const [tab, setTab] = useState('listings')
  const [notice, setNotice] = useState<{ text: string; error: boolean } | null>(null)
  const timer = useRef<number>()

  const t = useCallback((key: string) => texts[key] ?? '', [texts])

  const load = useCallback(() => {
    nui<Data>('panelData')
      .then((result) => {
        if (result.texts) setTexts(result.texts)
        if (result.ok) setData(result)
        else setNotice({ text: result.texts?.[`error_${result.error}`] ?? '', error: true })
      })
      .catch(() => undefined)
  }, [])

  useEffect(() => {
    if (bridge.initialized && bridge.visible) load()
  }, [bridge.initialized, bridge.visible, load])

  const call: Call = async (event, body, done = 'saved') => {
    const result = await nui<Data>(event, body).catch(() => ({ ok: false, error: 'timeout' }) as Data)
    if (result.ok) setData(result)
    setNotice({ text: result.ok ? t(done) : t(`error_${result.error}`), error: !result.ok })
    window.clearTimeout(timer.current)
    timer.current = window.setTimeout(() => setNotice(null), 2500)
    return result.ok ? result : null
  }

  if (!bridge.initialized) return null
  if (!data) return notice ? <p className="p-6 text-sm text-error">{notice.text}</p> : null

  return (
    <div className="flex h-screen w-screen flex-col overflow-hidden text-foreground">
      <header className="flex h-14 shrink-0 items-center gap-6 border-b border-border/40 px-6">
        <h1 className="text-base font-semibold">{t('title')}</h1>
        <MriSegmentedTabs
          className="w-[380px]"
          itemClassName="text-xs font-medium py-1"
          value={tab}
          onChange={setTab}
          items={[
            { id: 'listings', label: `${t('tab_listings')} (${data.listings.length})` },
            { id: 'lots', label: t('tab_lots') },
            { id: 'settings', label: t('tab_settings') },
          ]}
        />
        <span data-test="notice" className={cn('ml-auto text-sm', notice?.error ? 'text-error' : 'text-success')}>
          {notice?.text}
        </span>
      </header>
      <main className="min-h-0 flex-1">
        {tab === 'listings' && <Listings listings={data.listings} t={t} call={call} />}
        {tab === 'lots' && <Lots lots={data.settings.lots} t={t} call={call} />}
        {tab === 'settings' && <SettingsTab settings={data.settings} t={t} call={call} />}
      </main>
    </div>
  )
}
