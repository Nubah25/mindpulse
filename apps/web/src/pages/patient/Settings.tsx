import { useState } from 'react';
import { useMutation } from '@tanstack/react-query';
import { useTranslation } from 'react-i18next';
import { api, call } from '../../api/client';
import { useAuth } from '../../auth/AuthContext';
import { Card, Choice, Disclaimer, ErrorText } from '../../components/ui';
import { applyTheme, getTheme, type Theme } from '../../components/theme';

export function Settings() {
  const { t, i18n } = useTranslation();
  const { me, refreshMe } = useAuth();
  const [theme, setTheme] = useState<Theme>(getTheme());
  const p = me?.profile as Record<string, unknown> | null;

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
      <Card className="space-y-2">
        <h2 className="font-semibold">{t('settings.consent')}</h2>
        {([['consentStoreVoice', 'consentVoice'], ['consentShareCounsel', 'consentCounselor'], ['consentAnalytics', 'consentAnalytics']] as const).map(([field, label]) => (
          <label key={field} className="flex min-h-12 cursor-pointer items-start gap-3 rounded-2xl p-2 hover:bg-sand-50 dark:hover:bg-ink-950">
            <input type="checkbox" className="mt-1 h-5 w-5 accent-sage-600" checked={!!p?.[field]} onChange={(e) => save.mutate({ [field]: e.target.checked })} />
            <span>{t(`onboarding.${label}`)}</span>
          </label>
        ))}
        <ErrorText error={save.error} />
      </Card>
      <Disclaimer />
    </div>
  );
}
