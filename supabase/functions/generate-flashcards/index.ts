import { corsHeaders, errorResponse, jsonResponse } from "../_shared/cors.ts";
import {
  HttpError,
  logAiUsage,
  requireAuthenticatedAiUser,
  runInBackground,
} from "../_shared/auth.ts";
import { generateStructuredJson } from "../_shared/gemini.ts";
import {
  assertNonEmptyString,
  assertNumberInRange,
  assertOptionalString,
} from "../_shared/validation.ts";

interface FlashcardOutput {
  front: string;
  back: string;
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (req.method !== "POST") {
    return errorResponse("method_not_allowed", "POST required.", 405);
  }

  try {
    const auth = await requireAuthenticatedAiUser(req, "generate-flashcards");
    const body = await req.json().catch(() => ({}));

    const topic = assertNonEmptyString(body.topic, "topic", 240);
    const sourceText = assertOptionalString(body.sourceText, 12000) ?? "";
    const count = Math.round(assertNumberInRange(body.count, "count", 3, 25, 10));

    const result = await generateStructuredJson<{ cards: FlashcardOutput[] }>({
      systemInstruction:
        "Create concise, active-recall flashcards optimized for spaced repetition. Front should be a focused prompt/term; back should be a crisp accurate answer.",
      userPrompt: `Topic: ${topic}\nCount: ${count}\n${sourceText ? `Material:\n${sourceText}` : ""}`,
      maxOutputTokens: 1600,
      responseSchema: {
        type: "OBJECT",
        properties: {
          cards: {
            type: "ARRAY",
            items: {
              type: "OBJECT",
              properties: {
                front: { type: "STRING" },
                back: { type: "STRING" },
              },
              required: ["front", "back"],
            },
          },
        },
        required: ["cards"],
      },
      validator: (raw) => {
        const obj = raw as Record<string, unknown>;
        if (!Array.isArray(obj?.cards) || obj.cards.length === 0) {
          throw new HttpError(502, "invalid_ai_output", "No flashcards returned.");
        }
        const cards = obj.cards.slice(0, 25).map((c) => {
          const item = c as Record<string, unknown>;
          return {
            front: assertNonEmptyString(item.front, "card.front", 400),
            back: assertNonEmptyString(item.back, "card.back", 800),
          };
        });
        return { cards };
      },
    });

    runInBackground(
      logAiUsage(auth.adminClient, {
        userId: auth.userId,
        featureName: "generate-flashcards",
        modelName: result.model,
        promptTokens: result.promptTokens,
        completionTokens: result.completionTokens,
        totalTokens: result.totalTokens,
        status: "success",
        latencyMs: result.latencyMs,
      }),
    );

    return jsonResponse({ ok: true, data: result.data });
  } catch (err) {
    if (err instanceof HttpError) {
      return errorResponse(err.code, err.message, err.status);
    }
    return errorResponse("internal_error", "Flashcard generation failed.", 500);
  }
});
