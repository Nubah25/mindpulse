import { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { useTranslation } from 'react-i18next';
import { Card } from '../components/ui';
import logo from '../assets/brand/mindpulse-icon.svg';

/** Written next to the APK by the android-release workflow. */
interface AppInfo {
  version: string;
  build: number;
  commit: string;
  sizeBytes: number;
  builtAt: string;
}

const APK = '/download/MindPulse.apk';

/**
 * Public download page for the Android app (no sign-in): https://mindpulse-care.vercel.app/download.
 * The deploy workflow copies the newest APK from the private GitHub release into the site.
 */
export function Download() {
  const { t, i18n } = useTranslation();
  const [info, setInfo] = useState<AppInfo | null>(null);
  const [state, setState] = useState<'loading' | 'ready' | 'missing'>('loading');

  useEffect(() => {
    let alive = true;
    (async () => {
      const meta = await fetch('/download/app.json', { cache: 'no-store' }).catch(() => null);
      if (meta?.ok && meta.headers.get('content-type')?.includes('json')) {
        const j = (await meta.json().catch(() => null)) as AppInfo | null;
        if (alive && j) { setInfo(j); setState('ready'); return; }
      }
      // No details file (older build): is the app itself there?
      const head = await fetch(APK, { method: 'HEAD' }).catch(() => null);
      if (alive) setState(head?.ok && !head.headers.get('content-type')?.includes('html') ? 'ready' : 'missing');
    })();
    return () => { alive = false; };
  }, []);

  const mb = info ? Math.round(info.sizeBytes / 1048576) : null;
  const date = info ? new Date(info.builtAt).toLocaleDateString(i18n.language, { day: 'numeric', month: 'long', year: 'numeric' }) : '';
  const steps = [1, 2, 3, 4, 5].map((n) => t(`download.steps.${n}`));

  return (
    <main id="main" className="mx-auto max-w-xl space-y-6 p-6 py-10">
      <header className="space-y-2 text-center">
        <img src={logo} alt="" width={56} height={56} className="mx-auto h-14 w-14" />
        <h1 className="text-3xl font-semibold text-sage-800 dark:text-sage-100">{t('download.title')}</h1>
        <p className="text-ink-500 dark:text-sand-200">{t('download.subtitle')}</p>
      </header>

      <Card className="space-y-4 text-center">
        {state === 'missing' ? (
          <p role="status">{t('download.missing')}</p>
        ) : (
          <>
            <a
              href={APK}
              download="MindPulse.apk"
              aria-disabled={state !== 'ready'}
              className="inline-flex min-h-14 w-full items-center justify-center gap-2 rounded-2xl bg-sage-600 px-6 text-lg font-semibold text-white hover:bg-sage-700 focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-300"
            >
              ⬇ {mb ? t('download.buttonSize', { mb }) : t('download.button')}
            </a>
            {info && (
              <p className="text-sm text-ink-500 dark:text-sand-200">
                {t('download.version', { version: info.version, build: info.build, date })}
              </p>
            )}
          </>
        )}
        <p className="text-sm text-ink-500 dark:text-sand-200">{t('download.onComputer')} <strong className="whitespace-nowrap">mindpulse-care.vercel.app/download</strong></p>
      </Card>

      <Card className="space-y-3">
        <h2 className="text-lg font-semibold">{t('download.howTitle')}</h2>
        <ol className="list-decimal space-y-2 pl-5">
          {steps.map((s) => <li key={s}>{s}</li>)}
        </ol>
        <p className="rounded-2xl bg-sand-100 px-4 py-3 text-sm dark:bg-ink-950">{t('download.whyWarning')}</p>
        <p className="text-sm text-ink-500 dark:text-sand-200">{t('download.requirements')}</p>
      </Card>

      <p className="text-center">
        <Link to="/login" className="font-medium text-sage-700 underline dark:text-sage-200">{t('download.useWeb')}</Link>
      </p>
      <p className="text-center">
        <button type="button" onClick={() => void i18n.changeLanguage(i18n.language === 'bn' ? 'en' : 'bn')} className="min-h-11 rounded-xl px-3 text-sm text-ink-500 hover:bg-sand-100 dark:hover:bg-ink-900">
          {i18n.language === 'bn' ? 'English' : 'বাংলা'}
        </button>
      </p>
    </main>
  );
}
