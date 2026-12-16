import { useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';
import { Link, useNavigate } from 'react-router-dom';
import { api, authFetch, call, tokens } from '../../api/client';
import { useAuth } from '../../auth/AuthContext';
import { AppVersion, Button, Card, Choice, Disclaimer, ErrorText, Field, Input } from '../../components/ui';
import { applyTheme, getTheme, type Theme } from '../../components/theme';
import { WeeklyReminderSettings } from '../../weeklyProgress/shared';

export function Settings() {
  const { t, i18n } = useTranslation();
  const { refreshMe } = useAuth();
  const [theme, setTheme] = useState<Theme>(getTheme());

  const save = useMutation({
    mutationFn: (body: Record<string, unknown>) => call(api.PUT('/me/profile', { body })),
    onSuccess: () => refreshMe(),
  });

  return (
    <div className="max-w-2xl space-y-6">
      <h1 className="text-3xl font-semibold text-sage-800 dark:text-sage-100">{t('settings.title')}</h1>
      <Card className="space-y-3">
        <h2 className="font-semibold">{t('settings.language')}</h2>
        <div role="radiogroup" className="flex gap-2">
          {(['en', 'bn'] as const).map((l) => (
            <Choice key={l} name="lang" selected={i18n.language === l} onClick={() => { void i18n.changeLanguage(l); save.mutate({ language: l }); }}>
              {l === 'en' ? 'English' : 'বাংলা'}
            </Choice>
          ))}
        </div>
      </Card>
      <Card className="space-y-3">
        <h2 className="font-semibold">{t('settings.theme')}</h2>
        <div role="radiogroup" className="flex gap-2">
          {(['light', 'dark', 'system'] as const).map((th) => (
            <Choice key={th} name="theme" selected={theme === th} onClick={() => { setTheme(th); applyTheme(th); }}>{t(`settings.${th}`)}</Choice>
          ))}
        </div>
      </Card>
      <ErrorText error={save.error} />
      <WeeklyReminderSettings />
      <CompanionMemory />
      <MusicHistory />
      <VoiceNotes />
      <DownloadData />
      <DeleteAccount />
      <Disclaimer />
      <AppVersion />
    </div>
  );
}

/** How voice notes are kept: recordings, never turned into text, deletable any time. */
function VoiceNotes() {
  const { t } = useTranslation();
  return (
    <Card className="space-y-3">
      <h2 className="font-semibold">{t('settings.voiceTitle')}</h2>
      <p className="text-sm text-ink-700 dark:text-sand-200">{t('settings.voiceBody')}</p>
      <Link to="/app/journal" className="inline-flex min-h-12 items-center font-medium text-sage-700 underline dark:text-sage-200">{t('settings.voiceOpen')}</Link>
    </Card>
  );
}

/** "Download my data": everything kept about the person, as one JSON file. */
function DownloadData() {
  const { t } = useTranslation();
  const [done, setDone] = useState(false);
  const download = useMutation({
    mutationFn: async () => {
      const res = await authFetch('/me/export');
      if (!res.ok) throw new Error(t('common.error'));
      const name = /filename="([^"]+)"/.exec(res.headers.get('Content-Disposition') ?? '')?.[1] ?? 'mindpulse-my-data.json';
      const url = URL.createObjectURL(await res.blob());
      const a = Object.assign(document.createElement('a'), { href: url, download: name });
      document.body.append(a);
      a.click();
      a.remove();
      setTimeout(() => URL.revokeObjectURL(url), 1000);
    },
    onMutate: () => setDone(false),
    onSuccess: () => setDone(true),
  });
  return (
    <Card className="space-y-3">
      <h2 className="font-semibold">{t('settings.exportTitle')}</h2>
      <p className="text-sm text-ink-700 dark:text-sand-200">{t('settings.exportBody')}</p>
      <Button variant="secondary" disabled={download.isPending} onClick={() => download.mutate()}>
        {download.isPending ? t('settings.exporting') : t('settings.exportButton')}
      </Button>
      {done && <p role="status" className="text-sm text-sage-700 dark:text-sage-200">{t('settings.exportDone')}</p>}
      <ErrorText error={download.error} />
    </Card>
  );
}

/** "Delete my data" (spec §9.5): password + typed confirmation, then everything is removed. */
function DeleteAccount() {
  const { t } = useTranslation();
  const nav = useNavigate();
  const [open, setOpen] = useState(false);
  const [password, setPassword] = useState('');
  const [typed, setTyped] = useState('');
  const del = useMutation({
    mutationFn: () => call(api.DELETE('/me/account', { body: { password } })),
    onSuccess: () => {
      // The sign-in guard redirects as soon as the session ends, so leave the note where it can't be lost.
      sessionStorage.setItem('mp.accountDeleted', '1');
      tokens.clear();
      nav('/login', { replace: true });
    },
  });
  return (
    <Card className="space-y-3 ring-rose-100">
      <h2 className="font-semibold text-rose-700 dark:text-rose-100">{t('settings.deleteAccount')}</h2>
      <p className="text-sm text-ink-700 dark:text-sand-200">{t('settings.deleteBody')}</p>
      <p className="text-sm text-ink-500">{t('settings.deletePhoneNote')}</p>
      {!open ? (
        <Button variant="secondary" onClick={() => setOpen(true)}>{t('settings.deleteAccount')}…</Button>
      ) : (
        <form className="space-y-3" onSubmit={(e) => { e.preventDefault(); del.mutate(); }}>
          <Field label={t('settings.deletePassword')} htmlFor="del-pw"><Input id="del-pw" type="password" autoComplete="current-password" value={password} onChange={(e) => setPassword(e.target.value)} /></Field>
          <Field label={t('settings.deleteType')} htmlFor="del-type"><Input id="del-type" autoComplete="off" value={typed} onChange={(e) => setTyped(e.target.value)} /></Field>
          <ErrorText error={del.error} />
          <div className="flex flex-wrap gap-2">
            <button type="submit" disabled={!password || typed.trim() !== t('settings.deleteWord') || del.isPending}
              className="min-h-12 rounded-2xl bg-rose-700 px-5 font-medium text-white disabled:opacity-50">
              {del.isPending ? t('settings.deleting') : t('settings.deleteButton')}
            </button>
            <Button type="button" variant="ghost" onClick={() => setOpen(false)}>{t('common.cancel')}</Button>
          </div>
        </form>
      )}
    </Card>
  );
}

/** What the AI companion remembers about the person — visible and erasable by them only. */
function CompanionMemory() {
  const { t } = useTranslation();
  const qc = useQueryClient();
  const list = useQuery({ queryKey: ['chat', 'memory'], queryFn: () => call(api.GET('/chat/memory')) });
  const refresh = () => qc.invalidateQueries({ queryKey: ['chat', 'memory'] });
  const forget = useMutation({ mutationFn: (id: string) => call(api.DELETE('/chat/memory/{id}', { params: { path: { id } } })), onSuccess: refresh });
  const forgetAll = useMutation({ mutationFn: () => call(api.DELETE('/chat/memory')), onSuccess: refresh });
  return (
    <Card className="space-y-3">
      <h2 className="font-semibold">{t('settings.memoryTitle')}</h2>
      <p className="text-sm text-ink-500">{t('settings.memoryBody')}</p>
      {list.data?.length === 0 && <p className="text-sm">{t('settings.memoryEmpty')}</p>}
      <ul className="space-y-2">
        {list.data?.map((m) => (
          <li key={m.id} className="flex items-center justify-between gap-3 rounded-2xl bg-sand-100 px-4 py-2 dark:bg-ink-950">
            <span>{m.fact}</span>
            <Button variant="ghost" disabled={forget.isPending} onClick={() => forget.mutate(m.id)}>{t('settings.forget')}</Button>
          </li>
        ))}
      </ul>
      {!!list.data?.length && <Button variant="secondary" disabled={forgetAll.isPending} onClick={() => forgetAll.mutate()}>{t('settings.forgetAll')}</Button>}
      <ErrorText error={list.error ?? forget.error ?? forgetAll.error} />
    </Card>
  );
}

/** Delete listening sessions and song ratings (favourites and playlists stay). */
function MusicHistory() {
  const { t } = useTranslation();
  const qc = useQueryClient();
  const [done, setDone] = useState(false);
  const del = useMutation({
    mutationFn: () => call(api.DELETE('/music/history')),
    onSuccess: () => { setDone(true); void qc.invalidateQueries({ queryKey: ['music'] }); },
  });
  return (
    <Card className="space-y-3">
      <h2 className="font-semibold">{t('music.history.title')}</h2>
      <p className="text-sm text-ink-500">{t('music.history.body')}</p>
      {done && <p role="status" className="text-sm text-sage-800 dark:text-sage-100">{t('music.history.done')}</p>}
      <ErrorText error={del.error} />
      <Button variant="secondary" disabled={del.isPending} onClick={() => window.confirm(t('music.history.confirm')) && del.mutate()}>{t('music.history.delete')}</Button>
    </Card>
  );
}
