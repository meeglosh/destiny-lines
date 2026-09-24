export const NARRATION_LIMIT = 5;
export const NARRATION_MODEL = "gpt-4o-mini-tts-2025-12-15";
export const VOICES = ["marin", "cedar"] as const;
export type NarrationVoice = typeof VOICES[number];
export function isNarrationVoice(value: unknown): value is NarrationVoice {
  return VOICES.some(voice => voice === value);
}

/** Read only known written-reading fields, never client-supplied speech text. */
export function narrationText(content: any): string {
  const text: string[] = ["Your Destiny Lines reading.", content?.summary];
  for (const name of ["life", "head", "heart", "fate"]) {
    const line = content?.lines?.[name];
    text.push(line?.title, line?.body);
  }
  text.push(...(Array.isArray(content?.key_insights) ? content.key_insights : []));
  const timeline = content?.timeline;
  for (const name of ["near_future", "this_year", "long_term"]) text.push(timeline?.[name]);
  text.push("For entertainment and reflection only.");
  const result = text.filter(value => typeof value === "string" && value.trim()).join("\n\n")
    .replace(/[^\S\r\n]*\u2014[^\S\r\n]*/g, ", ");
  if (result.length > 18000) throw new Error("reading_too_long");
  return result;
}

/** Below the speech API's 4096-character limit and 2000 input-token limit for English. */
export function speechChunks(text: string): string[] {
  const chunks: string[] = [];
  let remaining = text.trim();
  while (remaining.length > 2500) {
    let end = remaining.lastIndexOf(". ", 2500);
    if (end < 1000) end = remaining.lastIndexOf(" ", 2500);
    if (end < 1) end = 2500; else end += 1;
    chunks.push(remaining.slice(0, end).trim());
    remaining = remaining.slice(end).trim();
  }
  if (remaining) chunks.push(remaining);
  return chunks;
}
