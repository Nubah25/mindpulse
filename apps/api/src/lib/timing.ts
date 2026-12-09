/**
 * Per-message timing for the chat pipeline (docs/chatbot-perf.md). One structured log line per message
 * — never the message text. Marks are milliseconds since the request arrived.
 */
export type Mark =
  | 'db_context_loaded' | 'keyword_check_done' | 'classifier_done' | 'gemini_request_sent' | 'gemini_first_token'
  | 'first_byte_sent_to_client' | 'gemini_done' | 'response_closed';

export interface ReplyStats {
  model?: string;
  inputTokens?: number;
  outputTokens?: number;
}

export function chatTimer(route: string) {
  const t0 = Date.now();
  const marks: Partial<Record<Mark, number>> = {};
  const info: Record<string, unknown> = {};
  return {
    mark(name: Mark) {
      marks[name] ??= Date.now() - t0;
    },
    set(fields: Record<string, unknown>) {
      Object.assign(info, fields);
    },
    /** Elapsed ms since the request arrived. */
    elapsed: () => Date.now() - t0,
    log() {
      if (process.env.NODE_ENV === 'test') return;
      console.log(JSON.stringify({ event: 'chat_timing', route, total_ms: Date.now() - t0, ...marks, ...info }));
    },
    marks,
  };
}
