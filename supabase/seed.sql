-- ==============================================================================
-- StudyMate AI Development & Testing Seed Data
-- ==============================================================================
-- Contains reference achievements and challenge definitions only.
-- Never includes hardcoded production accounts or credentials.

insert into public.achievements (code, title, description, xp_reward, icon_name)
values
  ('first_task', 'Task Starter', 'Complete your first study task.', 25, 'check'),
  ('focus_master', 'Deep Focus', 'Complete 5 Pomodoro study sessions.', 75, 'timer'),
  ('quiz_ace', 'Quiz Ace', 'Score 80% or higher on any quiz.', 100, 'quiz'),
  ('streak_7', '7-Day Streak', 'Study consistently for 7 consecutive days.', 150, 'flame'),
  ('rag_explorer', 'Document Scholar', 'Summarize and query a study PDF using AI.', 60, 'book')
on conflict (code) do nothing;

insert into public.daily_challenges (code, title, description, cadence, target_count, xp_reward)
values
  ('daily_focus_2', 'Double Focus Block', 'Complete 2 focus timer sessions today.', 'daily', 2, 40),
  ('daily_tasks_3', 'Task Trio', 'Complete 3 personal study tasks today.', 'daily', 3, 45),
  ('weekly_quiz_3', 'Weekly Practice', 'Finish 3 practice quizzes this week.', 'weekly', 3, 120)
on conflict (code) do nothing;
