// One-off: adds the Phase 3 endpoints/schemas to openapi.yaml. Kept for history.
const fs = require('fs');
const path = require('path');
const YAML = require('yaml');

const f = path.resolve(__dirname, '../openapi.yaml');
const head = '# MindPulse API contract — source for the generated TS (web) and Dart (mobile) clients.\n';
const doc = YAML.parse(fs.readFileSync(f, 'utf8'));
const S = doc.components.schemas;
const P = doc.paths;
const ref = (n) => ({ $ref: '#/components/schemas/' + n });
const json = (s) => ({ content: { 'application/json': { schema: s } } });
const idp = [{ $ref: '#/components/parameters/Id' }];
const err = { $ref: '#/components/responses/Error' };
const nullable = (r) => ({ oneOf: [r, { type: 'null' }] });

S.ChatMessage = { type: 'object', required: ['id', 'role', 'content', 'createdAt', 'crisisFlag'], properties: { id: { type: 'string' }, role: { type: 'string', enum: ['user', 'assistant', 'system'] }, content: { type: 'string' }, createdAt: { type: 'string', format: 'date-time' }, crisisFlag: { type: 'boolean' }, safeboxItemShown: { type: ['string', 'null'] } } };
S.Conversation = { type: 'object', required: ['id', 'startedAt', 'source'], properties: { id: { type: 'string' }, startedAt: { type: 'string', format: 'date-time' }, source: { type: 'string' }, messages: { type: 'array', items: ref('ChatMessage') } } };
S.ConversationSummary = { type: 'object', required: ['id', 'startedAt', 'updatedAt', 'source', 'messageCount'], properties: { id: { type: 'string' }, startedAt: { type: 'string', format: 'date-time' }, updatedAt: { type: 'string', format: 'date-time' }, source: { type: 'string' }, messageCount: { type: 'integer' } } };
S.SafeboxSuggestion = { type: 'object', properties: { kind: { type: ['string', 'null'], description: 'photo | voice | playlist | note, or null if the Safe Box is empty' } } };
S.ChatReply = {
  type: 'object',
  required: ['userMessage', 'assistantMessage', 'riskLevel', 'fallback'],
  description: 'With Accept: text/event-stream the same data arrives as SSE events: meta {userMessage,riskLevel,supportEvent,safeboxSuggestion,support} → delta {text}… (reset {text} replaces partial text on fallback) → done {assistantMessage,fallback,safety?,support}.',
  properties: { userMessage: ref('ChatMessage'), assistantMessage: ref('ChatMessage'), riskLevel: { type: 'string', enum: ['none', 'concern', 'crisis'] }, supportEvent: nullable(ref('SupportEvent')), safeboxSuggestion: nullable(ref('SafeboxSuggestion')), support: nullable(ref('EmergencySupport')), fallback: { type: 'boolean' }, safety: { type: 'boolean' } },
};
S.RiskDay = { type: 'object', required: ['date', 'score', 'band', 'label'], properties: { date: { type: 'string', format: 'date' }, score: { type: 'number', description: 'For drawing the trend only — never shown as a number.' }, band: { type: 'string', enum: ['low', 'moderate', 'high'] }, label: { type: 'string' } } };
S.RiskToday = { type: 'object', properties: { date: { type: ['string', 'null'] }, band: { type: ['string', 'null'] }, label: { type: ['string', 'null'] }, nextStep: { type: ['string', 'null'] }, supportEvent: nullable(ref('SupportEvent')) } };
S.GameSessionInput = { type: 'object', required: ['startedAt', 'completed', 'localHour', 'metrics'], properties: { startedAt: { type: 'string', format: 'date-time' }, endedAt: { type: 'string', format: 'date-time' }, completed: { type: 'boolean' }, localHour: { type: 'integer', minimum: 0, maximum: 23 }, metrics: { type: 'object', additionalProperties: true }, freeText: { type: 'string', maxLength: 1000, description: 'Only kept for lantern_drift, perspective_lens, echoes_of_joy, gratitude_constellation; runs through the crisis check.' }, source: { type: 'string', enum: ['mobile', 'web'] } } };
S.GameSessionResult = { type: 'object', required: ['session', 'riskLevel'], properties: { session: { type: 'object', properties: { id: { type: 'string' }, gameId: { type: 'string' }, startedAt: { type: 'string' }, completed: { type: 'boolean' } } }, riskLevel: { type: 'string' }, supportEvent: nullable(ref('SupportEvent')), support: nullable(ref('EmergencySupport')) } };
S.GameSession = { type: 'object', properties: { id: { type: 'string' }, startedAt: { type: 'string', format: 'date-time' }, endedAt: { type: ['string', 'null'] }, completed: { type: 'boolean' }, localHour: { type: 'integer' }, metrics: { type: 'object', additionalProperties: true }, freeText: { type: ['string', 'null'] }, source: { type: 'string' } } };
S.CrisisKeyword = { type: 'object', required: ['id', 'phrase', 'language', 'severity'], properties: { id: { type: 'string' }, phrase: { type: 'string' }, language: { type: 'string', enum: ['en', 'bn'] }, severity: { type: 'integer', minimum: 1, maximum: 3 } } };
S.CrisisKeywordInput = { type: 'object', required: ['phrase', 'language', 'severity'], properties: { phrase: { type: 'string' }, language: { type: 'string', enum: ['en', 'bn'] }, severity: { type: 'integer', minimum: 1, maximum: 3 } } };
S.Helpline = { type: 'object', required: ['id', 'country', 'name', 'phone', 'hours', 'isActive', 'verified'], properties: { id: { type: 'string' }, country: { type: 'string' }, name: { type: 'string' }, phone: { type: 'string' }, hours: { type: 'string' }, isActive: { type: 'boolean' }, verified: { type: 'boolean' } } };
S.HelplineInput = { type: 'object', properties: { country: { type: 'string' }, name: { type: 'string' }, phone: { type: 'string' }, hours: { type: 'string' }, isActive: { type: 'boolean' }, verified: { type: 'boolean' } } };

P['/chat/conversations'] = {
  get: { tags: ['chat'], operationId: 'listConversations', responses: { 200: { description: 'OK', ...json({ type: 'array', items: ref('ConversationSummary') }) } } },
  post: { tags: ['chat'], operationId: 'createConversation', requestBody: json({ type: 'object', properties: { source: { type: 'string', enum: ['mobile', 'web'] } } }), responses: { 201: { description: 'Created', ...json(ref('Conversation')) } } },
};
P['/chat/conversations/{id}'] = { get: { tags: ['chat'], operationId: 'getConversation', parameters: idp, responses: { 200: { description: 'OK', ...json(ref('Conversation')) }, 404: err } } };
P['/chat/conversations/{id}/messages'] = {
  post: {
    tags: ['chat'], operationId: 'sendChatMessage',
    description: 'Crisis pipeline (keywords + classifier) runs before any LLM call. Crisis → fixed safety message + emergency supportEvent. Rate-limited.',
    parameters: idp,
    requestBody: { required: true, ...json({ type: 'object', required: ['content'], properties: { content: { type: 'string', maxLength: 4000 } } }) },
    responses: { 201: { description: 'Reply (JSON). SSE when Accept: text/event-stream.', ...json(ref('ChatReply')) }, 404: err, 429: err },
  },
};
P['/risk/daily'] = { get: { tags: ['risk'], operationId: 'getDailyRisk', parameters: [{ name: 'from', in: 'query', schema: { type: 'string', format: 'date' } }, { name: 'to', in: 'query', schema: { type: 'string', format: 'date' } }], responses: { 200: { description: 'OK', ...json({ type: 'array', items: ref('RiskDay') }) } } } };
P['/risk/today'] = { get: { tags: ['risk'], operationId: 'getRiskToday', responses: { 200: { description: 'Soft label and suggested next step', ...json(ref('RiskToday')) } } } };
P['/games/{id}/sessions'] = {
  get: { tags: ['games'], operationId: 'listGameSessions', parameters: [...idp, { name: 'limit', in: 'query', schema: { type: 'integer' } }], responses: { 200: { description: 'OK', ...json({ type: 'array', items: ref('GameSession') }) } } },
  post: { tags: ['games'], operationId: 'createGameSession', parameters: idp, requestBody: { required: true, ...json(ref('GameSessionInput')) }, responses: { 201: { description: 'Logged', ...json(ref('GameSessionResult')) }, 400: err, 404: err } },
};
P['/admin/crisis-keywords'] = {
  get: { tags: ['admin'], operationId: 'adminListCrisisKeywords', responses: { 200: { description: 'OK', ...json({ type: 'array', items: ref('CrisisKeyword') }) } } },
  post: { tags: ['admin'], operationId: 'adminCreateCrisisKeyword', requestBody: { required: true, ...json(ref('CrisisKeywordInput')) }, responses: { 201: { description: 'Created', ...json(ref('CrisisKeyword')) }, 409: err } },
};
P['/admin/crisis-keywords/{id}'] = {
  put: { tags: ['admin'], operationId: 'adminUpdateCrisisKeyword', parameters: idp, requestBody: { required: true, ...json(ref('CrisisKeywordInput')) }, responses: { 200: { description: 'OK', ...json(ref('CrisisKeyword')) } } },
  delete: { tags: ['admin'], operationId: 'adminDeleteCrisisKeyword', parameters: idp, responses: { 204: { description: 'Deleted' } } },
};
P['/admin/helplines'] = {
  get: { tags: ['admin'], operationId: 'adminListHelplines', responses: { 200: { description: 'OK', ...json({ type: 'array', items: ref('Helpline') }) } } },
  post: { tags: ['admin'], operationId: 'adminCreateHelpline', requestBody: { required: true, ...json(ref('HelplineInput')) }, responses: { 201: { description: 'Created', ...json(ref('Helpline')) } } },
};
P['/admin/helplines/{id}'] = {
  put: { tags: ['admin'], operationId: 'adminUpdateHelpline', parameters: idp, requestBody: { required: true, ...json(ref('HelplineInput')) }, responses: { 200: { description: 'OK', ...json(ref('Helpline')) } } },
  delete: { tags: ['admin'], operationId: 'adminDeleteHelpline', parameters: idp, responses: { 204: { description: 'Deleted' } } },
};
P['/admin/games'] = { get: { tags: ['admin'], operationId: 'adminListGames', responses: { 200: { description: 'OK', ...json({ type: 'array', items: ref('Game') }) } } } };
P['/admin/games/{id}/config'] = {
  put: {
    tags: ['admin'], operationId: 'adminUpdateGameConfig',
    description: 'Must keep every existing top-level key with the same JSON type; lists cannot be emptied.',
    parameters: idp,
    requestBody: { required: true, ...json({ type: 'object', required: ['config'], properties: { config: { type: 'object', additionalProperties: true } } }) },
    responses: { 200: { description: 'OK', ...json(ref('Game')) }, 400: err },
  },
};

fs.writeFileSync(f, head + YAML.stringify(doc, { lineWidth: 0 }));
const ops = Object.values(P).flatMap((p) => Object.values(p));
console.log(Object.keys(P).length, 'paths;', ops.filter((o) => o['x-status']).length, 'operations still planned');
