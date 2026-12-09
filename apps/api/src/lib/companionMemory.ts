/**
 * Companion memory: durable things a person told the chatbot about themselves, kept encrypted and
 * used to personalise later replies ("Since music usually helps when you're stressed…").
 * One fact per topic key (a newer statement replaces the older one); at most MAX_MEMORIES per person.
 */
import { prisma } from './prisma';
import { decrypt, encrypt } from './crypto';

export const MAX_MEMORIES = 20;

export async function loadMemories(userId: string) {
  const rows = await prisma.companionMemory.findMany({ where: { userId }, orderBy: { updatedAt: 'desc' }, take: MAX_MEMORIES });
  return rows.map((r) => ({ id: r.id, key: r.key, fact: decrypt(r.fact), updatedAt: r.updatedAt }));
}

export async function rememberFacts(userId: string, facts: { key: string; fact: string }[]) {
  for (const f of facts) {
    await prisma.companionMemory.upsert({
      where: { userId_key: { userId, key: f.key } },
      create: { userId, key: f.key, fact: encrypt(f.fact) },
      update: { fact: encrypt(f.fact) },
    });
  }
  if (!facts.length) return;
  // Keep only the most recent MAX_MEMORIES.
  const stale = await prisma.companionMemory.findMany({ where: { userId }, orderBy: { updatedAt: 'desc' }, skip: MAX_MEMORIES, select: { id: true } });
  if (stale.length) await prisma.companionMemory.deleteMany({ where: { id: { in: stale.map((s) => s.id) } } });
}
