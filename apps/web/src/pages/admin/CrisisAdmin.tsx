import { useState, type FormEvent } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';
import { api, call, type Schemas } from '../../api/client';
import { Button, Card, ErrorText, Field, Input } from '../../components/ui';

type Keyword = Schemas['CrisisKeyword'];
type Helpline = Schemas['Helpline'];

const select = 'min-h-12 rounded-xl border border-sand-300 bg-white px-3 dark:border-ink-700 dark:bg-ink-900';

export function CrisisAdmin() {
  const { t } = useTranslation();
  return (
    <div className="space-y-8">
      <h1 className="text-3xl font-semibold text-sage-800 dark:text-sage-100">{t('admin.sections.crisis')}</h1>
      <Keywords />
      <Helplines />
      <p className="text-sm text-ink-500">Every change here is recorded in the audit log.</p>
    </div>
  );
}

function Keywords() {
  const { t } = useTranslation();
  const qc = useQueryClient();
  const list = useQuery({ queryKey: ['admin', 'keywords'], queryFn: () => call(api.GET('/admin/crisis-keywords')) });
  const [phrase, setPhrase] = useState('');
  const [language, setLanguage] = useState<'en' | 'bn'>('en');
  const [severity, setSeverity] = useState(3);
  const refresh = () => qc.invalidateQueries({ queryKey: ['admin', 'keywords'] });
  const add = useMutation({
    mutationFn: () => call(api.POST('/admin/crisis-keywords', { body: { phrase, language, severity } })),
    onSuccess: () => { setPhrase(''); void refresh(); },
  });
  const del = useMutation({
    mutationFn: (id: string) => call(api.DELETE('/admin/crisis-keywords/{id}', { params: { path: { id } } })),
    onSuccess: () => void refresh(),
  });

  const submit = (e: FormEvent) => { e.preventDefault(); if (phrase.trim()) add.mutate(); };
  const groups = (['en', 'bn'] as const).map((l) => [l, (list.data ?? []).filter((k: Keyword) => k.language === l)] as const);

  return (
    <Card className="space-y-4">
      <div>
        <h2 className="text-xl font-semibold">{t('adminCrisis.keywords')}</h2>
        <p className="text-sm text-ink-500">{t('adminCrisis.keywordsHelp')}</p>
      </div>
      <form onSubmit={submit} className="flex flex-wrap items-end gap-3">
        <div className="min-w-64 flex-1"><Field label={t('adminCrisis.phrase')} htmlFor="kw"><Input id="kw" value={phrase} onChange={(e) => setPhrase(e.target.value)} /></Field></div>
        <Field label={t('adminCrisis.language')} htmlFor="kwl">
          <select id="kwl" className={select} value={language} onChange={(e) => setLanguage(e.target.value as 'en' | 'bn')}><option value="en">English</option><option value="bn">বাংলা</option></select>
        </Field>
        <Field label={t('adminCrisis.severity')} htmlFor="kws">
          <select id="kws" className={select} value={severity} onChange={(e) => setSeverity(Number(e.target.value))}>
            {[3, 2, 1].map((s) => <option key={s} value={s}>{t(`adminCrisis.sev.${s}`)}</option>)}
          </select>
        </Field>
        <Button type="submit" disabled={add.isPending || !phrase.trim()}>{t('adminCrisis.add')}</Button>
      </form>
      <ErrorText error={add.error ?? del.error ?? list.error} />
      <div className="grid gap-6 md:grid-cols-2">
        {groups.map(([lang, rows]) => (
          <div key={lang}>
            <h3 className="mb-2 text-sm font-semibold uppercase tracking-wide text-ink-500">{lang === 'en' ? 'English' : 'বাংলা'} · {rows.length}</h3>
            <ul className="divide-y divide-sand-200 dark:divide-ink-700">
              {rows.map((k) => (
                <li key={k.id} className="flex items-center justify-between gap-2 py-2">
                  <span><span className="font-medium">{k.phrase}</span> <span className={`ml-2 rounded-full px-2 py-0.5 text-xs ${k.severity === 3 ? 'bg-rose-100 text-rose-700' : 'bg-sand-100 text-ink-700'}`}>{k.severity}</span></span>
                  <Button variant="ghost" className="min-h-10 text-sm" onClick={() => { if (confirm(`Delete “${k.phrase}”?`)) del.mutate(k.id); }}>{t('adminCrisis.delete')}</Button>
                </li>
              ))}
            </ul>
          </div>
        ))}
      </div>
    </Card>
  );
}

function Helplines() {
  const { t } = useTranslation();
  const qc = useQueryClient();
  const list = useQuery({ queryKey: ['admin', 'helplines'], queryFn: () => call(api.GET('/admin/helplines')) });
  const empty = { country: 'BD', name: '', phone: '', hours: '24/7' };
  const [draft, setDraft] = useState(empty);
  const refresh = () => qc.invalidateQueries({ queryKey: ['admin', 'helplines'] });
  const add = useMutation({
    mutationFn: () => call(api.POST('/admin/helplines', { body: draft })),
    onSuccess: () => { setDraft(empty); void refresh(); },
  });
  const update = useMutation({
    mutationFn: ({ id, body }: { id: string; body: Partial<Helpline> }) => call(api.PUT('/admin/helplines/{id}', { params: { path: { id } }, body })),
    onSuccess: () => void refresh(),
  });
  const del = useMutation({
    mutationFn: (id: string) => call(api.DELETE('/admin/helplines/{id}', { params: { path: { id } } })),
    onSuccess: () => void refresh(),
  });

  return (
    <Card className="space-y-4">
      <div>
        <h2 className="text-xl font-semibold">{t('adminCrisis.helplines')}</h2>
        <p className="text-sm text-ink-500">{t('adminCrisis.helplinesHelp')}</p>
      </div>
      <div className="overflow-x-auto">
        <table className="w-full text-left">
          <thead className="text-sm text-ink-500">
            <tr>
              <th className="py-2 pr-3 font-medium">{t('adminCrisis.country')}</th>
              <th className="py-2 pr-3 font-medium">{t('adminCrisis.name')}</th>
              <th className="py-2 pr-3 font-medium">{t('adminCrisis.phone')}</th>
              <th className="py-2 pr-3 font-medium">{t('adminCrisis.hours')}</th>
              <th className="py-2 pr-3 font-medium">{t('adminCrisis.active')}</th>
              <th className="py-2 pr-3 font-medium">{t('adminCrisis.verified')}</th>
              <th />
            </tr>
          </thead>
          <tbody className="divide-y divide-sand-200 dark:divide-ink-700">
            {(list.data ?? []).map((h) => (
              <tr key={h.id}>
                <td className="py-2 pr-3">{h.country}</td>
                <td className="py-2 pr-3">{h.name}</td>
                <td className="whitespace-nowrap py-2 pr-3 font-mono">{h.phone}</td>
                <td className="py-2 pr-3">{h.hours}</td>
                <td className="py-2 pr-3"><input type="checkbox" aria-label={`${t('adminCrisis.active')}: ${h.name}`} className="h-5 w-5 accent-sage-600" checked={h.isActive} onChange={(e) => update.mutate({ id: h.id, body: { isActive: e.target.checked } })} /></td>
                <td className="py-2 pr-3"><input type="checkbox" aria-label={`${t('adminCrisis.verified')}: ${h.name}`} className="h-5 w-5 accent-sage-600" checked={h.verified} onChange={(e) => update.mutate({ id: h.id, body: { verified: e.target.checked } })} /></td>
                <td className="py-2"><Button variant="ghost" className="min-h-10 text-sm" onClick={() => { if (confirm(`Delete “${h.name}”?`)) del.mutate(h.id); }}>{t('adminCrisis.delete')}</Button></td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
      <form onSubmit={(e) => { e.preventDefault(); add.mutate(); }} className="grid gap-3 sm:grid-cols-[6rem_1fr_12rem_10rem_auto] sm:items-end">
        <Field label={t('adminCrisis.country')} htmlFor="hc"><Input id="hc" maxLength={2} value={draft.country} onChange={(e) => setDraft({ ...draft, country: e.target.value.toUpperCase() })} /></Field>
        <Field label={t('adminCrisis.name')} htmlFor="hn"><Input id="hn" value={draft.name} onChange={(e) => setDraft({ ...draft, name: e.target.value })} /></Field>
        <Field label={t('adminCrisis.phone')} htmlFor="hp"><Input id="hp" type="tel" value={draft.phone} onChange={(e) => setDraft({ ...draft, phone: e.target.value })} /></Field>
        <Field label={t('adminCrisis.hours')} htmlFor="hh"><Input id="hh" value={draft.hours} onChange={(e) => setDraft({ ...draft, hours: e.target.value })} /></Field>
        <Button type="submit" disabled={add.isPending || !draft.name || !draft.phone}>{t('adminCrisis.add')}</Button>
      </form>
      <ErrorText error={add.error ?? update.error ?? del.error ?? list.error} />
    </Card>
  );
}
