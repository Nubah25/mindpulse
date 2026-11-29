/**
 * Non-destructive: copy the current wording from seed-data into the ACTIVE question
 * sets (matched by type + key), so a text-only change doesn't need a wipe-and-reseed.
 *   npx tsx scripts/sync-question-text.ts
 */
import 'dotenv/config';
import { PrismaClient, type QuestionSetType } from '@prisma/client';
import { QUESTION_SETS } from '../prisma/seed-data';

const prisma = new PrismaClient();

async function main() {
  let changed = 0;
  for (const s of QUESTION_SETS) {
    const set = await prisma.questionSet.findFirst({ where: { type: s.type as QuestionSetType, isActive: true }, include: { questions: true } });
    if (!set) continue;
    for (const q of s.questions) {
      const row = set.questions.find((x) => x.key === q.key);
      if (row && (row.text !== q.text || row.textBn !== (q.textBn ?? null))) {
        await prisma.question.update({ where: { id: row.id }, data: { text: q.text, textBn: q.textBn ?? null } });
        console.log(`  ${s.type}/${q.key}: "${row.text}" → "${q.text}"`);
        changed++;
      }
    }
  }
  console.log(`${changed} question(s) updated.`);
}

main().finally(() => prisma.$disconnect());
