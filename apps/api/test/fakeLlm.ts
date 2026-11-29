import type { ChatTurn, Llm, RiskLevel } from '../src/lib/llm';

/** Deterministic stand-in for Gemini that records exactly what it was sent. */
export class FakeLlm implements Llm {
  classifyCalls: string[] = [];
  replyCalls: { system: string; history: ChatTurn[]; message: string }[] = [];
  classifier: RiskLevel | 'throw' = 'none';
  reply: string[] | 'throw' | 'throw-midway' = ['I hear you. ', 'That sounds really hard.'];

  async classifyRisk(text: string): Promise<RiskLevel> {
    this.classifyCalls.push(text);
    if (this.classifier === 'throw') throw new Error('classifier down');
    return this.classifier;
  }

  async *streamReply(system: string, history: ChatTurn[], message: string): AsyncIterable<string> {
    this.replyCalls.push({ system, history, message });
    if (this.reply === 'throw') throw new Error('llm down');
    if (this.reply === 'throw-midway') {
      yield 'Partial ';
      throw new Error('stream broke');
    }
    for (const c of this.reply) yield c;
  }

  async gentleSummary(): Promise<string> {
    return 'It sounds like today asked a lot of you.';
  }
}
