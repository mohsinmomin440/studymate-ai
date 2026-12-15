import { corsHeaders, errorResponse, jsonResponse } from "../_shared/cors.ts";
import {
  HttpError,
  logAiUsage,
  requireAuthenticatedAiUser,
  runInBackground,
} from "../_shared/auth.ts";
import { embedText768, generateStructuredJson } from "../_shared/gemini.ts";
import { assertNonEmptyString } from "../_shared/validation.ts";

interface RagQaResult {
  answer: string;
  citations: string[];
  groundedInDocument: boolean;
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (req.method !== "POST") {
    return errorResponse("method_not_allowed", "POST required.", 405);
  }

  try {
    const auth = await requireAuthenticatedAiUser(req, "document-question-answering");
    const body = await req.json().catch(() => ({}));

    const documentId = assertNonEmptyString(body.documentId, "documentId", 64);
    const question = assertNonEmptyString(body.question, "question", 1500);

    const [docRes, queryEmbedding] = await Promise.all([
      auth.userClient
        .from("documents")
        .select("id, title, extracted_text, body_text")
        .eq("id", documentId)
        .maybeSingle(),
      embedText768(question),
    ]);

    const { data: doc, error: docErr } = docRes;
    if (docErr || !doc) {
      throw new HttpError(403, "forbidden", "Document not found or access denied.");
    }

    const { data: matches, error: matchErr } = await auth.userClient.rpc(
      "match_document_chunks",
      {
        p_document_id: documentId,
        p_query_embedding: `[${queryEmbedding.join(",")}]`,
        p_match_count: 5,
      },
    );

    if (matchErr) {
      throw new HttpError(500, "rag_search_failed", matchErr.message);
    }

    const chunkContexts = Array.isArray(matches) && matches.length > 0
      ? matches.map(
          (m: { chunk_index: number; content: string }) =>
            `[Chunk #${m.chunk_index}] ${m.content}`,
        )
      : [((doc.extracted_text || doc.body_text || "").slice(0, 6000))];

    if (chunkContexts.every((c) => c.trim().length === 0)) {
      throw new HttpError(
        400,
        "no_document_content",
        "No indexed content available for this document yet. Run summarize-document first.",
      );
    }

    const result = await generateStructuredJson<RagQaResult>({
      systemInstruction:
        "Answer the student's question strictly using the provided document excerpts. " +
        "If the answer is not in the excerpts, state clearly that the document does not cover it.",
      userPrompt:
        `Document: ${doc.title}\n\nRetrieved Excerpts:\n${chunkContexts.join("\n\n")}\n\nQuestion: ${question}`,
      responseSchema: {
        type: "OBJECT",
        properties: {
          answer: { type: "STRING" },
          citations: { type: "ARRAY", items: { type: "STRING" } },
          groundedInDocument: { type: "BOOLEAN" },
        },
        required: ["answer", "citations", "groundedInDocument"],
      },
      validator: (raw) => {
        const obj = raw as Record<string, unknown>;
        return {
          answer: assertNonEmptyString(obj?.answer, "answer", 8000),
          citations: Array.isArray(obj?.citations)
            ? obj.citations.filter((c): c is string => typeof c === "string").slice(0, 6)
            : [],
          groundedInDocument: Boolean(obj?.groundedInDocument),
        };
      },
    });

    runInBackground(
      logAiUsage(auth.adminClient, {
        userId: auth.userId,
        featureName: "document-question-answering",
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
    return errorResponse("internal_error", "Document Q&A failed.", 500);
  }
});
