export type Theme = 'light' | 'dark' | 'system';

export function getTheme(): Theme {
  const t = localStorage.getItem('mp.theme');
  return t === 'light' || t === 'dark' ? t : 'system';
}

export function applyTheme(t: Theme = getTheme()) {
  localStorage.setItem('mp.theme', t);
  const dark = t === 'dark' || (t === 'system' && window.matchMedia('(prefers-color-scheme: dark)').matches);
  document.documentElement.classList.toggle('dark', dark);
}
