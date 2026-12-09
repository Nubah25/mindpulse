/** Calm palette: sage/teal primary, warm sand neutrals, soft rose for support. */
export default {
  content: ['./index.html', './src/**/*.{ts,tsx}'],
  darkMode: 'class',
  theme: {
    extend: {
      colors: {
        sage: { 50: '#f1f7f5', 100: '#dcebe6', 200: '#b9d7ce', 300: '#8fbdb0', 400: '#649f90', 500: '#468476', 600: '#2f6f6a', 700: '#285955', 800: '#234846', 900: '#1f3c3a' },
        sand: { 50: '#fbf9f5', 100: '#f4efe6', 200: '#e8dfcf', 300: '#d6c8ad' },
        // ink-500 is the secondary-text grey; it lightens in dark mode (index.css) to keep WCAG AA contrast.
        ink: { 500: 'rgb(var(--ink-500) / <alpha-value>)', 700: '#36404a', 900: '#1d2329', 950: '#12161a' },
        rose: { 50: '#fdf3f2', 100: '#fae1de', 500: '#c4564b', 600: '#a8443a', 700: '#8a372f' },
      },
      fontFamily: { sans: ['"Hind Siliguri"', 'Inter', 'system-ui', 'sans-serif'] },
    },
  },
  plugins: [],
};
