// AI Prompts for Learning Path Tracker

export const promptTemplates = {
  // Learning goal suggestions
  goalSuggestions: (userGoal, currentSkills) => `
You are a helpful learning advisor. A user wants to achieve this goal: "${userGoal}".
Their current skills include: ${currentSkills || 'beginner level'}.

Provide 3-5 specific, actionable learning suggestions that will help them achieve their goal.
Each suggestion should include:
1. A clear action item
2. Estimated time commitment
3. Difficulty level (beginner/intermediate/advanced)
4. Brief explanation of why it's important

Format your response as a JSON array of objects with fields: title, description, timeEstimate, difficulty, reasoning.
`,

  // Study plan generation
  studyPlan: (goal, timeframe, currentLevel) => `
Create a detailed study plan for achieving this goal: "${goal}".
Timeframe: ${timeframe}
Current level: ${currentLevel}

Break down the learning path into weekly milestones with specific activities.
Include a mix of theory, practice, and review sessions.

Format as JSON with structure: { weeks: [{ week: number, milestone: string, activities: [{ type: string, title: string, duration: string }] }] }
`,

  // Progress analysis
  progressAnalysis: (goalData, progressData) => `
Analyze the learning progress for this goal: "${goalData.title}".
Current progress: ${goalData.progress}%
Recent activities: ${JSON.stringify(progressData.recentActivities)}

Provide insights on:
1. Progress pace assessment
2. Potential obstacles or challenges
3. Recommendations for improvement
4. Motivation boost suggestions

Format as JSON with fields: paceAssessment, challenges, recommendations, motivationTips.
`,

  // Milestone suggestions
  milestoneBreakdown: (goalTitle, goalDescription) => `
Break down this learning goal into 5-7 achievable milestones: "${goalTitle}".
Description: ${goalDescription}

Each milestone should be:
- Specific and measurable
- Achievable within 1-2 weeks
- Build upon previous milestones
- Include practical deliverables

Format as JSON array with fields: title, description, estimatedDuration, deliverables.
`
};

export const getPrompt = (type, ...args) => {
  const template = promptTemplates[type];
  return template ? template(...args) : null;
};
