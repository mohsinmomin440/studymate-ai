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
  assertStringArray,
} from "../_shared/validation.ts";

interface PlanBlock {
  dayLabel: string;
  timeRange: string;
  title: string;
  subjectName: string;
  durationMinutes: number;
  sessionType: "study" | "revision" | "break" | "recovery";
}

interface GeneratedPlan {
  title: string;
  blocks: PlanBlock[];
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (req.method !== "POST") {
    return errorResponse("method_not_allowed", "POST required.", 405);
  }

  try {
    const auth = await requireAuthenticatedAiUser(req, "generate-study-plan");
    const body = await req.json().catch(() => ({}));

    const dailyHours = assertNumberInRange(body.dailyHours, "dailyHours", 0.5, 16, 3);
    const horizon = body.horizon === "daily" ? "daily" : "weekly";
    const dailyGoal = assertOptionalString(body.dailyGoal, 500) ?? "Balanced exam and task preparation";
    const subjects = assertStringArray(body.subjects, 20, 100);
    const weakSubjects = assertStringArray(body.weakSubjects, 10, 100);
    const pendingTasks = assertStringArray(body.pendingTasks, 25, 150);
    const upcomingExams = assertStringArray(body.upcomingExams, 15, 150);

    const prompt = [
      `Create a structured ${horizon} study plan for ${dailyHours} hours per day.`,
      `Daily Goal: ${dailyGoal}`,
      `Subjects: ${subjects.join(", ") || "General coursework"}`,
      `Weak Subjects needing extra revision: ${weakSubjects.join(", ") || "None specified"}`,
      `Pending/Overdue Tasks: ${pendingTasks.join("; ") || "None"}`,
      `Upcoming Exams: ${upcomingExams.join("; ") || "None"}`,
      "Include focused study blocks, spaced revision blocks, short breaks, and missed-task recovery blocks.",
    ].join("\n");

    const result = await generateStructuredJson<GeneratedPlan>({
      systemInstruction:
        "You are an academic study planner. Produce realistic, time-boxed study schedules with breaks and prioritized weak-subject revision.",
      userPrompt: prompt,
      maxOutputTokens: 2400,
      responseSchema: {
        type: "OBJECT",
        properties: {
          title: { type: "STRING" },
          blocks: {
            type: "ARRAY",
            items: {
              type: "OBJECT",
              properties: {
                dayLabel: { type: "STRING" },
                timeRange: { type: "STRING" },
                title: { type: "STRING" },
                subjectName: { type: "STRING" },
                durationMinutes: { type: "INTEGER" },
                sessionType: {
                  type: "STRING",
                  enum: ["study", "revision", "break", "recovery"],
                },
              },
              required: [
                "dayLabel",
                "timeRange",
                "title",
                "subjectName",
                "durationMinutes",
                "sessionType",
              ],
            },
          },
        },
        required: ["title", "blocks"],
      },
      validator: (raw) => {
        const obj = raw as Record<string, unknown>;
        const title = assertNonEmptyString(obj?.title, "plan.title", 200);
        if (!Array.isArray(obj?.blocks) || obj.blocks.length === 0) {
          throw new HttpError(502, "invalid_ai_output", "Plan contained zero blocks.");
        }
        const blocks: PlanBlock[] = obj.blocks.slice(0, 35).map((item) => {
          const b = item as Record<string, unknown>;
          const type = ["study", "revision", "break", "recovery"].includes(
            String(b.sessionType),
          )
            ? (b.sessionType as PlanBlock["sessionType"])
            : "study";
          return {
            dayLabel: assertNonEmptyString(b.dayLabel, "dayLabel", 40),
            timeRange: assertNonEmptyString(b.timeRange, "timeRange", 40),
            title: assertNonEmptyString(b.title, "title", 180),
            subjectName: assertNonEmptyString(b.subjectName, "subjectName", 100),
            durationMinutes: assertNumberInRange(b.durationMinutes, "durationMinutes", 5, 360, 45),
            sessionType: type,
          };
        });
        return { title, blocks };
      },
    });

    runInBackground(
      logAiUsage(auth.adminClient, {
        userId: auth.userId,
        featureName: "generate-study-plan",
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
    return errorResponse("internal_error", "Study plan generation failed.", 500);
  }
});
