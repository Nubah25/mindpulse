import { logoUrl } from './look';

/**
 * A game's logo (the same SVG as the app), never recoloured. Decorative next to the game's name (alt=""); pass
 * `label` where it stands alone ("<Game name> logo"). A game without a logo (a retired one) gets a grey placeholder.
 */
export function GameLogo({ id, size = 64, label, className = '' }: { id: string; size?: number; label?: string; className?: string }) {
  const src = logoUrl(id, size);
  if (!src) {
    return (
      <span
        role={label ? 'img' : undefined}
        aria-label={label}
        aria-hidden={label ? undefined : true}
        className={`grid shrink-0 place-items-center bg-sand-200 text-ink-500 dark:bg-ink-700 ${className}`}
        style={{ width: size, height: size, borderRadius: (size * 26) / 96, fontSize: size * 0.45 }}
      >
        🎮
      </span>
    );
  }
  return <img src={src} alt={label ?? ''} width={size} height={size} draggable={false} className={`shrink-0 ${className}`} style={{ width: size, height: size }} />;
}
