import { readFileSync } from 'node:fs';

const gameTokens = JSON.parse(readFileSync(new URL('./src/games/tokens.json', import.meta.url), 'utf8'));
/** Brand tokens shared with the phone: assets/brand/brand.json. */
const brand = JSON.parse(readFileSync(new URL('../../assets/brand/brand.json', import.meta.url), 'utf8'));

/** Calm palette: sage/teal primary, warm sand neutrals, soft rose for support. */
export default {
  content: ['./index.html', './src/**/*.{ts,tsx}'],
  darkMode: 'class',
  theme: {
    extend: {
      colors: {
        brand: { logoBackground: brand.logoBackground, primary: brand.primary },
        sage: { 50: '#f1f7f5', 100: '#dcebe6', 200: '#b9d7ce', 300: '#8fbdb0', 400: '#649f90', 500: '#468476', 600: '#2f6f6a', 700: '#285955', 800: '#234846', 900: '#1f3c3a' },
        sand: { 50: '#fbf9f5', 100: '#f4efe6', 200: '#e8dfcf', 300: '#d6c8ad' },
        // ink-500 is the secondary-text grey; it lightens in dark mode (index.css) to keep WCAG AA contrast.
        ink: { 500: 'rgb(var(--ink-500) / <alpha-value>)', 700: '#36404a', 900: '#1d2329', 950: '#12161a' },
        rose: { 50: '#fdf3f2', 100: '#fae1de', 500: '#c4564b', 600: '#a8443a', 700: '#8a372f' },
        // Companion support bar: calm tints, never alarming. Text on tint ≥ 4.5:1 in light and dark.
        helpline: { tint: '#e3f1f4', 'tint-hover': '#d3e9ee', ink: '#1f5d6b', 'dark-tint': '#173840', 'dark-tint-hover': '#1d4550', 'dark-ink': '#bfe6ee' },
        // Each game's logo gradient: game-<id>-start / game-<id>-end (src/games/tokens.json; same as the app's GameLook).
        game: Object.fromEntries(Object.entries(gameTokens).map(([id, t]) => [id, { start: t.start, end: t.end }])),
        safebox: { tint: '#efeafa', 'tint-hover': '#e4dcf6', ink: '#4b3a7a', 'dark-tint': '#2b2540', 'dark-tint-hover': '#352d4f', 'dark-ink': '#d9cff5' },
      },
      fontFamily: { sans: ['"Hind Siliguri"', 'Inter', 'system-ui', 'sans-serif'] },
      // Weekly Progress Thank You card: scale 0.9 → 1 with a fade; petals drift out and fade once.
      keyframes: {
        'ty-in': { from: { opacity: '0', transform: 'scale(0.9)' }, to: { opacity: '1', transform: 'scale(1)' } },
        'ty-fade': { from: { opacity: '0' }, to: { opacity: '1' } },
        'ty-petal': {
          '0%': { opacity: '0', transform: 'translate(0, 0) scale(1)' },
          '15%': { opacity: '0.95' },
          '100%': { opacity: '0', transform: 'translate(var(--dx), var(--dy)) scale(0.5)' },
        },
      },
      animation: {
        'ty-in': 'ty-in 350ms ease-out both',
        'ty-fade': 'ty-fade 250ms ease-out both',
        'ty-petal': 'ty-petal 1500ms ease-out both',
      },
    },
  },
  plugins: [],
};
