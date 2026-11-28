import { useTranslation } from 'react-i18next';
import { Card } from '../components/ui';

export function Placeholder({ title, phase }: { title: string; phase: number }) {
  const { t } = useTranslation();
  return (
    <div className="space-y-6">
      <h1 className="text-3xl font-semibold text-sage-800 dark:text-sage-100">{title}</h1>
      <Card>
        <p className="text-ink-500">{t('dashboard.comingSoon')} (Phase {phase}).</p>
      </Card>
    </div>
  );
}
