// The web's schedule preview uses the same timing rules as the server (apps/api/src/lib/rxReminders.ts):
// these cases match apps/api/test/unit/rxReminders.test.ts. Timing only — doses are never computed.
// Run: npm run test:unit -w apps/web
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { DEFAULT_DAILY as D, DEFAULT_OFFSETS as O, doseMissing, endOf, phaseTimes, phasesReady, reminderCount, slotTime } from '../src/pages/patient/rx/schedule.ts';

const START = '2026-12-20'; // a Sunday

test('slot times: before food −30, after food +15, empty stomach = wake-up (morning), bedtime, evening halfway', () => {
  assert.equal(slotTime('morning', 'before', D, O), '07:30');
  assert.equal(slotTime('morning', 'after', D, O), '08:15');
  assert.equal(slotTime('morning', 'none', D, O), '08:00');
  assert.equal(slotTime('noon', 'before', D, O), '13:30');
  assert.equal(slotTime('night', 'after', D, O), '21:15');
  assert.equal(slotTime('morning', 'empty', D, O), '07:30');
  assert.equal(slotTime('night', 'empty', D, O), '20:30');
  assert.equal(slotTime('bedtime', 'after', D, O), '23:00');
  assert.equal(slotTime('evening', 'none', D, O), '17:30');
  assert.equal(slotTime('morning', 'before', { ...D, breakfast: '00:10' }, { before: 45, after: 20 }), '00:00');
});

test('a time set for the medicine wins; clock times are used as they are; as needed has none', () => {
  assert.deepEqual(phaseTimes({ slots: { morning: '1', night: '1' }, slotTimes: { night: '22:30' } }, D, O), ['08:00', '22:30']);
  assert.deepEqual(phaseTimes({ times: ['20:00', '08:00'] }, D, O), ['08:00', '20:00']);
  assert.deepEqual(phaseTimes({ asNeeded: true }, D, O), []);
});

test('1+0+1 for 7 days: 14 reminders, last day the 26th; a continuing one has no count and no end', () => {
  const p = [{ slots: { morning: '1', night: '1' }, duration: { n: 7, unit: 'day' } }];
  assert.equal(reminderCount(p, START, D, O), 14);
  assert.equal(endOf(p, START), '2026-12-26');
  const c = [{ slots: { night: '1' }, duration: null }];
  assert.equal(reminderCount(c, START, D, O), null);
  assert.equal(endOf(c, START), null);
});

test('every other day for 10 days: 5; weekly on Friday for 4 weeks: 4; a taper adds up its parts', () => {
  assert.equal(reminderCount([{ slots: { morning: '1' }, repeat: 'alternate', duration: { n: 10, unit: 'day' } }], START, D, O), 5);
  assert.equal(reminderCount([{ slots: { morning: '1' }, repeat: 'weekly', weekday: 5, duration: { n: 4, unit: 'week' } }], START, D, O), 4);
  const taper = [{ slots: { morning: '1', night: '1' }, duration: { n: 7, unit: 'day' } }, { slots: { night: '1' }, duration: { n: 7, unit: 'day' } }];
  assert.equal(reminderCount(taper, START, D, O), 21);
  assert.equal(endOf(taper, START), '2027-01-02');
  assert.equal(endOf([{ slots: { morning: '1' }, duration: { n: 1, unit: 'month' } }], '2027-01-31'), '2027-02-27');
});

test('the dose must be copied: a slot with no dose and no dose text is missing; ready needs a when for each part', () => {
  assert.equal(doseMissing('', [{ slots: { night: '' } }]), true);
  assert.equal(doseMissing('1 tablet', [{ slots: { night: '' } }]), false);
  assert.equal(doseMissing('', [{ slots: { night: '½' } }]), false);
  assert.equal(phasesReady([{ slots: {} }]), false);
  assert.equal(phasesReady([{ slots: { night: '' }, duration: null }, { slots: { night: '' } }]), false); // only the last part may continue
  assert.equal(phasesReady([{ repeat: 'weekly', weekday: null, slots: { morning: '' } }]), false);
  assert.equal(phasesReady([{ slots: { morning: '' } }]), true);
});
