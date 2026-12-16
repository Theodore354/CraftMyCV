const test = require('node:test');
const assert = require('node:assert/strict');
const { getAiProvider, prepareAiRequest } = require('../lib/ai_provider.js');

test('no default provider and no arbitrary egress destination', () => {
  assert.equal(getAiProvider(undefined), null);
  assert.equal(prepareAiRequest('https://elsewhere.example', 'Edit text', {}), null);
});
test('Groq uses the allowed open-weight model with JSON response and a bounded output', () => {
  const request = prepareAiRequest('groq', 'Keep facts intact', { rawText: 'Fictional CV' });
  assert.equal(request.url, 'https://api.groq.com/openai/v1/chat/completions');
  assert.equal(request.payload.model, 'openai/gpt-oss-20b');
  assert.equal(request.payload.response_format.type, 'json_object');
  assert.equal(request.payload.max_completion_tokens, 1200);
  assert.equal(request.payload.messages[1].content, '{"rawText":"Fictional CV"}');
  assert.equal('tools' in request.payload, false);
});
test('OpenAI is a separate explicit option', () => {
  const request = prepareAiRequest('openai', 'Edit text', {});
  assert.equal(request.url, 'https://api.openai.com/v1/chat/completions');
  assert.equal(request.payload.model, 'gpt-4o-mini');
  assert.equal('reasoning_effort' in request.payload, false);
});
