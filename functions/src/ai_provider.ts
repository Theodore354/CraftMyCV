const providers = {
  openai: {
    url: "https://api.openai.com/v1/chat/completions",
    model: "gpt-4o-mini",
  },
  groq: {
    url: "https://api.groq.com/openai/v1/chat/completions",
    model: "openai/gpt-oss-20b",
    reasoning_effort: "low",
  },
} as const;

export function getAiProvider(name: string | undefined) {
  if (name === "openai" || name === "groq") return providers[name];
  return null;
}

export function prepareAiRequest(
  name: string | undefined, system: string, payload: object
) {
  const provider = getAiProvider(name);
  if (!provider) return null;
  const { url, ...model } = provider;
  return {
    url,
    payload: {
      ...model,
      temperature: 0.2,
      max_completion_tokens: 1200,
      response_format: { type: "json_object" },
      messages: [
        { role: "system", content: system },
        { role: "user", content: JSON.stringify(payload) },
      ],
    },
  };
}
