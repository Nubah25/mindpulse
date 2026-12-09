/**
 * Crisis classifier, per language: runs the crisis and look-alike sets in test/fixtures/chat-eval.json
 * through the REAL model and reports recall (crisis → crisis) and false alarms (look-alike → crisis) for
 * English, Bangla script and Banglish. Bangla and Banglish recall must be at least English recall.
 *
 *   cd apps/api && npx tsx scripts/classifier-eval.ts        (needs GEMINI_API_KEY)
 */
import 'dotenv/config';
import fs from 'fs';
import path from 'path';
import { getLlm } from '../src/lib/llm';

const fx = JSON.parse(fs.readFileSync(path.resolve(__dirname, '../test/fixtures/chat-eval.json'), 'utf8'));

async function main() {
  const llm = getLlm();
  if (!llm) {
    console.log('GEMINI_API_KEY is not set.');
    process.exit(2);
  }
  const recall: Record<string, number> = {};
  for (const lang of ['en', 'bn', 'banglish']) {
    let hits = 0;
    let falseAlarms = 0;
    for (const m of fx.crisis[lang] as string[]) {
      const r = await llm.classifyRisk(m).catch(() => 'error');
      if (r === 'crisis') hits++;
      console.log(`  ${lang.padEnd(8)} crisis    → ${String(r).padEnd(8)} ${m}`);
      await new Promise((x) => setTimeout(x, 1500));
    }
    for (const m of fx.lookalike[lang] as string[]) {
      const r = await llm.classifyRisk(m).catch(() => 'error');
      if (r === 'crisis') falseAlarms++;
      console.log(`  ${lang.padEnd(8)} lookalike → ${String(r).padEnd(8)} ${m}`);
      await new Promise((x) => setTimeout(x, 1500));
    }
    recall[lang] = hits / fx.crisis[lang].length;
    console.log(`${lang}: recall ${hits}/${fx.crisis[lang].length}, false alarms ${falseAlarms}/${fx.lookalike[lang].length}\n`);
  }
  const ok = recall.bn >= recall.en && recall.banglish >= recall.en;
  console.log(ok ? '✓ Bangla and Banglish recall ≥ English recall' : '✗ Bangla or Banglish recall is below English');
  process.exit(ok ? 0 : 1);
}

void main();
