/**
 * The generated Dart client serialises every unset optional field as `null`.
 * For partial-update style bodies we treat `null` as "not provided" (clear a
 * text field by sending an empty string instead). Applied recursively to objects,
 * not to array elements.
 */
export function stripNulls<T>(value: T): T {
  if (Array.isArray(value)) return value.map((v) => (v && typeof v === 'object' ? stripNulls(v) : v)) as T;
  if (value && typeof value === 'object') {
    const out: Record<string, unknown> = {};
    for (const [k, v] of Object.entries(value)) {
      if (v === null) continue;
      out[k] = v && typeof v === 'object' ? stripNulls(v) : v;
    }
    return out as T;
  }
  return value;
}
