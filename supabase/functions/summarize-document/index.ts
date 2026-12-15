import { corsHeaders, errorResponse, jsonResponse } from "../_shared/cors.ts";
import {
  HttpError,
  logAiUsage,
  requireAuthenticatedAiUser,
  runInBackground,
} from "../_shared/auth.ts";
import { embedTexts768Batch, generateStructuredJson } from "../_shared/gemini.ts";
import { assertNonEmptyString, chunkText } from "../_shared/validation.ts";

interface SummaryResult {
  summary: string;
  keyPoints: string[];
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (req.method !== "POST") {
    return errorResponse("method_not_allowed", "POST required.", 405);
  }

  try {
    const auth = await requireAuthenticatedAiUser(req, "summarize-document");
    const body = await req.json().catch(() => ({}));
    const documentId = assertNonEmptyString(body.documentId, "documentId", 64);

    // Authorize document access through caller's RLS-enforced client.
    const { data: doc, error: docErr } = await auth.userClient
      .from("documents")
      .select("id, owner_id, title, body_text, extracted_text")
      .eq("id", documentId)
      .maybeSingle();

    if (docErr || !doc) {
      throw new HttpError(403, "forbidden", "Document not found or access denied.");
    }

    const rawText = (
      (typeof body.textOverride === "string" && body.textOverride.trim()) ||
      doc.extracted_text ||
      doc.body_text ||
      ""
    ).trim();

    if (rawText.length < 20) {
      throw new HttpError(
        400,
        "insufficient_text",
        "Document does not contain enough readable text to summarize.",
      );
    }

    const chunks = chunkText(rawText, 1100, 150);
    const shouldIndex = doc.owner_id === auth.userId && chunks.length > 0;

    // Run RAG batch embeddings and Gemini summarization in parallel for minimum latency.
    const indexChunksPromise = shouldIndex
      ? (async () => {
          const [vectors] = await Promise.all([
            embedTexts768Batch(chunks),
            auth.adminClient
              .from("document_chunks")
              .delete()
              .eq("document_id", doc.id),
          ]);
          const rows = chunks.map((content, i) => ({
            document_id: doc.id,
            owner_id: auth.userId,
            chunk_index: i,
            content,
            embedding: `[${vectors[i].join(",")}]`,
            token_count: Math.ceil(content.length / 4),
          }));
          await auth.adminClient.from("document_chunks").insert(rows);
        })()
      : Promise.resolve();

    const summaryPromise = generateStructuredJson<SummaryResult>({
      systemInstruction:
        "Summarize the provided academic document clearly and extract concise exam-ready key points.",
      userPrompt: `Title: ${doc.title}\n\nContent:\n${rawText.slice(0, 24000)}`,
      maxOutputTokens: 1600,
      responseSchema: {
        type: "OBJECT",
        properties: {
          summary: { type: "STRING" },
          keyPoints: {
            type: "ARRAY",
            items: { type: "STRING" },
          },
        },
        required: ["summary", "keyPoints"],
      },
      validator: (raw) => {
        const obj = raw as Record<string, unknown>;
        return {
          summary: assertNonEmptyString(obj?.summary, "summary", 6000),
          keyPoints: Array.isArray(obj?.keyPoints)
            ? obj.keyPoints
                .filter((x): x is string => typeof x === "string" && x.trim().length > 0)
                .slice(0, 15)
            : [],
        };
      },
    });

    const [, result] = await Promise.all([indexChunksPromise, summaryPromise]);

    if (doc.owner_id === auth.userId) {
      runInBackground(
        auth.adminClient.from("document_summaries").upsert(
          {
            document_id: doc.id,
            owner_id: auth.userId,
            summary_text: result.data.summary,
            key_points: result.data.keyPoints,
            model_used: result.model,
          },
          { onConflict: "document_id" },
        ),
      );
    }

    runInBackground(
      logAiUsage(auth.adminClient, {
        userId: auth.userId,
        featureName: "summarize-document",
        modelName: result.model,
        promptTokens: result.promptTokens,
        completionTokens: result.completionTokens,
        totalTokens: result.totalTokens,
        status: "success",
        latencyMs: result.latencyMs,
      }),
    );

    return jsonResponse({
      ok: true,
      data: {
        ...result.data,
        chunksIndexed: chunks.length,
      },
    });
  } catch (err) {
    if (err instanceof HttpError) {
      return errorResponse(err.code, err.message, err.status);
    }
    return errorResponse("internal_error", "Document summarization failed.", 500);
  }
});
