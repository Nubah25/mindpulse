import type { ChatTurn, Llm, RiskLevel, TurnAnalysis } from '../src/lib/llm';

/** Deterministic stand-in for Gemini that records exactly what it was sent. */
export class FakeLlm implements Llm {
  classifyCalls: string[] = [];
  replyCalls: { system: string; history: ChatTurn[]; message: string; hint?: string }[] = [];
  classifier: RiskLevel | 'throw' = 'none';
  reply: string[] | 'throw' | 'throw-midway' = ['I hear you. ', 'That sounds really hard.'];
  analyzeCalls: { history: ChatTurn[]; message: string }[] = [];
  analysis: TurnAnalysis | 'throw' = { emotions: ['neutral'], intensity: 'low', need: 'listening', language: 'en', vague: false, memories: [] };

  async analyzeTurn(history: ChatTurn[], message: string): Promise<TurnAnalysis> {
    this.analyzeCalls.push({ history, message });
    if (this.analysis === 'throw') throw new Error('analysis down');
    // Like the real model, the analysis carries the same risk verdict the classifier would give —
    // unless the classifier is "down", in which case no verdict comes back and the pipeline must cope.
    return { ...this.analysis, risk: this.analysis.risk ?? (this.classifier === 'throw' ? undefined : this.classifier) };
  }

  classifierDelayMs = 0;
  classifierResolvedAt = 0;

  async classifyRisk(text: string): Promise<RiskLevel> {
    this.classifyCalls.push(text);
    if (this.classifierDelayMs) await new Promise((r) => setTimeout(r, this.classifierDelayMs));
    this.classifierResolvedAt = Date.now();
    if (this.classifier === 'throw') throw new Error('classifier down');
    return this.classifier;
  }

  async *streamReply(system: string, history: ChatTurn[], message: string, stats?: { model?: string }, hint?: string): AsyncIterable<string> {
    if (stats) stats.model = 'fake';
    this.replyCalls.push({ system, history, message, hint });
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
