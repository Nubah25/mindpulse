import { describe, expect, it } from 'vitest';
import fs from 'fs';
import path from 'path';
import { APP_VERSION } from '../../src/lib/version';

describe('version', () => {
  it('matches the root package.json, the web and API packages, and the mobile pubspec', () => {
    const read = (p: string) => fs.readFileSync(path.resolve(__dirname, '../../../../', p), 'utf8');
    expect(JSON.parse(read('package.json')).version).toBe(APP_VERSION);
    expect(JSON.parse(read('apps/api/package.json')).version).toBe(APP_VERSION);
    expect(JSON.parse(read('apps/web/package.json')).version).toBe(APP_VERSION);
    const line = read('apps/mobile/pubspec.yaml').split('\n').find((l) => l.startsWith('version: '));
    expect(line?.trim().slice('version: '.length).split('+')[0]).toBe(APP_VERSION);
  });
});
