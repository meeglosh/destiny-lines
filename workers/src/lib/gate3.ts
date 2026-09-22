// Gate 3 (palm classifier) definition — CLAUDE.md §6.2.
//
// This file is the SINGLE SOURCE OF TRUTH for the classifier's model, prompt, and
// schema. analyze-palm imports it, and the offline calibration harness
// (Scripts/calibrate/gate3_calibrate.py) parses it, so a threshold can never be
// measured against a prompt that differs from the one in production.
//
// If you change the model or the prompt, the thresholds are invalidated: re-run the
// calibration sweep before shipping (§6.2a).

export const GATE3_MODEL = "gpt-5.4-nano";

// The "not a drawing" clause is load-bearing, not padding. On 2026-09-22 the app's own
// hand medallion artwork passed this gate and burned a full reading call before the
// reading model's refusal marker caught it. Raising GATE3_CONFIDENCE_THRESHOLD was the
// obvious fix and the wrong one: the same image scored 0.86 on one run and 0.97 on the
// next, so no cutoff separates it reliably, and every point of threshold also rejects
// genuine palms shot in poor light. Naming the failure mode in the prompt fixed it
// deterministically and changed no other verdict in the probe set.
export const GATE3_PROMPT =
  "Decide if the image is a clear PHOTOGRAPH of a real human PALM (palmar side, lines visible). Backs of hands are not palms. Drawings, illustrations, paintings, 3D renders, statues, mannequins, gloves and screenshots of hands are NOT palms — set is_palm false with reason no_hand.";

export const GATE3_SCHEMA = {
  type: "object",
  additionalProperties: false,
  required: ["is_palm", "confidence", "reason"],
  properties: {
    is_palm: { type: "boolean" },
    confidence: { type: "number" },
    reason: {
      type: "string",
      enum: ["no_hand", "back_of_hand", "too_dark", "too_blurry", "partial", "ok"],
    },
  },
} as const;
