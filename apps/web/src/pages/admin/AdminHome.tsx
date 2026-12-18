import { Link } from 'react-router-dom';
import { useTranslation } from 'react-i18next';
import { useAuth } from '../../auth/AuthContext';
import { Card } from '../../components/ui';

const SECTIONS = [
  ['questions', 'Versioned editor — edits create a new version and never change past answers.', 0],
  ['games', 'Content for the five games: cue cards, words, levels and coloring pages.', 0],
  ['music', 'Songs the team picks by hand for a music category, such as Bangla & South Asian.', 0],
  ['medicine', 'Draft → in review → approved. Only a pharmacist reviewer can approve.', 0],
  ['crisis', 'English and Bangla crisis phrases; helplines per country (verify numbers).', 0],
  ['analytics', 'Active users, Weekly Progress completion and bands, risk bands, game and chat usage (k ≥ 10).', 0],
  ['moderation', 'Flagged content, redacted by default; every reveal is audit-logged.', 0],
  ['models', 'Risk model versions and validation metrics.', 0],
  ['audit', 'Who changed what, and every access to sensitive data.', 0],
] as const;

const REVIEWER_SECTIONS = [
  ['medicine', 'Approve or send back medicines that admins submit. Patients only ever see approved items.', 0],
  ['prescriptions', 'Check uploaded prescriptions against the medicines and reminder times patients set.', 0],
] as const;

export function AdminHome() {
  const { t } = useTranslation();
  const { me } = useAuth();
  const sections = me?.role === 'pharmacist_reviewer' ? REVIEWER_SECTIONS : SECTIONS;
  return (
    <div className="space-y-6">
      <h1 className="text-3xl font-semibold text-sage-800 dark:text-sage-100">{t('admin.title')}</h1>
      <p className="max-w-3xl rounded-2xl bg-sand-100 px-4 py-3 text-sm text-ink-700 dark:bg-ink-900 dark:text-sand-200">
        {me?.role === 'pharmacist_reviewer'
          ? 'You see only what is needed to check a prescription: first name, age, the medicines and reminder times the patient set, and the file itself. Every file you open is recorded in the audit log. Journals, chats and answers are never shown.'
          : t('admin.privacy')}
      </p>
      <div className="grid gap-4 md:grid-cols-2 xl:grid-cols-4">
        {sections.map(([k, desc, phase]) => (
          <Link key={k} to={`/admin/${k}`} className="block focus:outline-none focus-visible:ring-4 focus-visible:ring-sage-200 rounded-3xl">
            <Card className="h-full transition hover:ring-sage-300">
              <h2 className="font-semibold">{t(`admin.sections.${k}`)}</h2>
              <p className="mt-2 text-sm text-ink-500">{desc}</p>
              {phase > 0 && <p className="mt-3 text-xs uppercase tracking-wide text-sage-600">Phase {phase}</p>}
            </Card>
          </Link>
        ))}
      </div>
    </div>
  );
}
