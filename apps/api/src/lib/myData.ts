/**
 * "Download my data": everything MindPulse keeps about one person, in one readable JSON file.
 *
 * Encrypted text (journal, chat, companion memories, game reflections, picture titles) is decrypted for its owner.
 * Left out, and said so inside the file: sign-in secrets, staff review records, and big files (pictures and
 * prescription uploads are listed, not attached: they can be several MB, and each can be saved from the app).
 *
 * A test fails when a table that holds a userId is neither exported here nor listed in NOT_EXPORTED, so a new
 * table can't be left out by accident.
 */
import { decrypt } from './crypto';
import { modeLabel } from './games';
import { prisma } from './prisma';
import { softLabelFor } from '../risk/rules';
import { signAudioToken } from './audioUrl';
import { safeboxItemDto } from '../routes/safebox';

/** How long the download link for each voice recording in the file works. */
export const EXPORT_LINK_SECONDS = 24 * 60 * 60;

/** Prisma models (by name) whose rows go into the export. */
export const EXPORTED_TABLES = [
  'PatientProfile', 'CurrentMedicine', 'EmergencyContact', 'Device', 'Checkin', 'Assessment', 'JournalEntry',
  'GameSession', 'GameProgress', 'GameSettings', 'MoodCanvasArtwork', 'ChatConversation', 'CompanionMemory',
  'DailyRiskIndex', 'SupportEvent', 'SafeboxItemMeta', 'SafeboxItem', 'MedicineSuggestion', 'UserPrescription', 'PrescriptionUpload', 'PrescriptionScan',
  'FavoriteTrack', 'Playlist', 'TrackOpinion', 'ListenSession', 'MusicRecent',
] as const;

/** Models with a userId that are deliberately not exported, and why (the reason also goes into the file). */
export const NOT_EXPORTED: Record<string, string> = {
  RefreshToken: 'Sign-in tokens: secrets that keep you signed in, not information about you.',
  ModerationFlag: 'Records staff use to review safety alerts. Ask the MindPulse team if you would like to see them.',
  StoredFile: 'Your voice recordings themselves (too big for this file). Each voice note below has a link that downloads the original recording for 24 hours.',
};

const NOT_INCLUDED = [
  'Your password (only a one-way hash is stored, which cannot be turned back into the password).',
  'The push-notification address of each device.',
  ...Object.values(NOT_EXPORTED),
  'The numbers behind each day label (the app shows only the label). Ask the MindPulse team if you would like them.',
  'MoodCanvas pictures, prescription files and prescription photos themselves: they are listed here, and each picture can be exported as a PNG from MoodCanvas.',
  'Safe Box photos and voice notes themselves: they are listed here, and each can be opened from your Safe Box.',
];

const plain = (s: string | null | undefined) => (s == null ? null : decrypt(s));
const q = (questionKey: string, text: string) => ({ questionKey, question: text });

/** `baseUrl` (e.g. https://host/api/v1) makes each kept voice recording a 24-hour download link. */
export async function exportMyData(userId: string, opts: { baseUrl?: string } = {}) {
  const w = { where: { userId } } as const;
  const old = { orderBy: { createdAt: 'asc' as const } };
  const [
    user, profile, medicines, contacts, devices, checkins, assessments, journal, sessions, progress, settings, pictures,
    chats, memories, risk, support, safebox, safeboxItems, suggestions, prescriptions, uploads, scans, favourites, playlists, opinions, listens, recent,
  ] = await Promise.all([
    prisma.user.findUniqueOrThrow({ where: { id: userId }, select: { id: true, email: true, role: true, status: true, createdAt: true, lastLoginAt: true } }),
    prisma.patientProfile.findUnique(w),
    prisma.currentMedicine.findMany({ ...w, ...old }),
    prisma.emergencyContact.findMany({ ...w, ...old }),
    prisma.device.findMany({ ...w, ...old, select: { platform: true, lastSeenAt: true, createdAt: true } }),
    prisma.checkin.findMany({ ...w, ...old, include: { answers: { include: { question: { select: { key: true, text: true } } } } } }),
    prisma.assessment.findMany({ ...w, ...old, include: { answers: { include: { question: { select: { key: true, text: true } } } } } }),
    prisma.journalEntry.findMany({ ...w, ...old }),
    prisma.gameSession.findMany({ ...w, orderBy: { startedAt: 'asc' }, include: { game: { select: { title: true } } } }),
    prisma.gameProgress.findMany({ ...w, orderBy: { gameId: 'asc' } }),
    prisma.gameSettings.findUnique(w),
    prisma.moodCanvasArtwork.findMany({ ...w, orderBy: { clientCreatedAt: 'asc' }, omit: { png: true, state: true, thumb: true } }),
    prisma.chatConversation.findMany({ ...w, orderBy: { startedAt: 'asc' }, include: { messages: { orderBy: { createdAt: 'asc' } } } }),
    prisma.companionMemory.findMany({ ...w, ...old }),
    prisma.dailyRiskIndex.findMany({ ...w, orderBy: { date: 'asc' } }),
    prisma.supportEvent.findMany({ ...w, ...old }),
    prisma.safeboxItemMeta.findMany({ ...w, ...old }),
    prisma.safeboxItem.findMany({ where: { userId, deletedAt: null }, ...old }),
    prisma.medicineSuggestion.findMany({ ...w, ...old, include: { medicine: { select: { name: true } } } }),
    prisma.userPrescription.findMany({ ...w, ...old, include: { reminders: { orderBy: { scheduledFor: 'asc' } } } }),
    prisma.prescriptionUpload.findMany({ ...w, ...old, omit: { data: true } }),
    prisma.prescriptionScan.findMany({ ...w, ...old }),
    prisma.favoriteTrack.findMany({ ...w, ...old, include: { track: { select: { title: true, artist: true } } } }),
    prisma.playlist.findMany({ where: { userId, deletedAt: null }, ...old, include: { items: { orderBy: { position: 'asc' }, include: { track: { select: { title: true, artist: true } } } } } }),
    prisma.trackOpinion.findMany({ ...w, ...old, include: { track: { select: { title: true, artist: true } } } }),
    prisma.listenSession.findMany({ ...w, orderBy: { startedAt: 'asc' } }),
    prisma.musicRecent.findMany({ ...w, orderBy: { lastPlayedAt: 'desc' }, include: { track: { select: { title: true, artist: true } } } }),
  ]);

  const answers = (list: { question: { key: string; text: string }; value: unknown }[]) =>
    list.map((a) => ({ ...q(a.question.key, a.question.text), answer: a.value }));
  const noIds = <T extends { userId?: string }>(row: T) => {
    const { userId: _u, ...rest } = row;
    return rest;
  };

  return {
    about: {
      what: 'Everything MindPulse keeps about you, as of the date below.',
      exportedAt: new Date().toISOString(),
      notIncluded: NOT_INCLUDED,
      dayLabels:
        'How each day looked, in the same words the app uses. MindPulse works this out each night from how you used the app (journal, games, voice and chat) to decide when to offer more support. It is not a diagnosis.',
    },
    account: user,
    profile: profile && noIds(profile),
    currentMedicines: medicines.map(noIds),
    emergencyContacts: contacts.map(noIds),
    devices,
    checkins: checkins.map(({ answers: a, userId: _u, ...c }) => ({ ...c, answers: answers(a) })),
    assessments: assessments.map(({ answers: a, userId: _u, ...c }) => ({ ...c, answers: answers(a) })),
    journal: journal.map((e) => {
      const base = { type: e.type, source: e.source, createdAt: e.createdAt, deletedAt: e.deletedAt, crisisFlag: e.crisisFlag };
      if (e.type === 'text') return { ...base, text: plain(e.text), sentimentScore: e.sentimentScore };
      const ready = e.audioStatus === 'ready' && e.audioKey && opts.baseUrl;
      return {
        ...base,
        title: plain(e.title),
        mood: e.mood,
        recordedAt: e.recordedAt,
        durationMs: e.audioDurationMs,
        audio: e.audioStatus ?? 'missing',
        audioType: e.audioMime,
        audioSha256: e.audioSha256,
        // Older voice entries from before recordings were kept: their words, which are all that was saved.
        ...(e.transcript || e.text ? { text: plain(e.transcript ?? e.text) } : {}),
        ...(ready
          ? { downloadUrl: `${opts.baseUrl}/journal-audio/${signAudioToken({ entryId: e.id, userId, key: e.audioKey! }, EXPORT_LINK_SECONDS)}?download=1` }
          : {}),
      };
    }),
    chat: chats.map((c) => ({
      ...noIds(c),
      messages: c.messages.map((m) => ({ role: m.role, content: plain(m.content), language: m.language, riskLevel: m.riskLevel, createdAt: m.createdAt })),
    })),
    companionMemories: memories.map((m) => ({ ...noIds(m), fact: plain(m.fact) })),
    games: {
      sessions: sessions.map(({ game, userId: _u, ...s }) => ({ game: game.title, ...s, modeLabel: modeLabel(s.gameId, s.mode), freeText: plain(s.freeText) })),
      progress: progress.map((p) => ({ gameId: p.gameId, state: p.state, platform: p.platform, updatedAt: p.clientUpdatedAt })),
      settings: settings && noIds(settings),
      moodCanvasPictures: pictures.map((a) => ({ ...noIds(a), title: plain(a.title) })),
    },
    dayLabels: risk.map((r) => ({ date: r.date, label: softLabelFor(r.band) })),
    supportShown: support.map(noIds),
    safeBoxTitles: safebox.map(noIds),
    safeBox: safeboxItems.map((row) => {
      const { kind, title, text, caption, durationSec, hasFile, fileMime, createdAt, updatedAt } = safeboxItemDto(row);
      return { kind, title, text, caption, durationSec, file: hasFile ? fileMime : null, createdAt, updatedAt };
    }),
    medicine: {
      suggestionsShown: suggestions.map(({ medicine, userId: _u, ...s }) => ({ medicine: medicine.name, ...s })),
      prescriptions: prescriptions.map(noIds),
      prescriptionFiles: uploads.map(noIds),
      // What MindPulse read from each prescription photo (decrypted for you). The photos themselves are not attached.
      prescriptionScans: scans.map((sc) => ({
        status: sc.status, pages: sc.imageKeys.length, photosDeletedAt: sc.imageDeletedAt, doctorName: sc.doctorNameNote, prescribedOn: sc.prescribedOn,
        reading: sc.extraction ? JSON.parse(decrypt(sc.extraction)) : null, createdAt: sc.createdAt, confirmedAt: sc.confirmedAt,
      })),
    },
    music: {
      favourites: favourites.map((f) => ({ title: f.track.title, artist: f.track.artist, addedAt: f.createdAt })),
      playlists: playlists.map(({ items, userId: _u, deletedAt: _d, ...pl }) => ({ ...pl, tracks: items.map((i) => ({ title: i.track.title, artist: i.track.artist })) })),
      opinions: opinions.map((o) => ({ title: o.track.title, artist: o.track.artist, opinion: o.opinion, at: o.updatedAt })),
      listening: listens.map(noIds),
      recentlyPlayed: recent.map((r) => ({ title: r.track.title, artist: r.track.artist, playedAt: r.lastPlayedAt })),
    },
  };
}
