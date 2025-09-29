// Analysis Prompts for Learning Path Tracker

export const analysisPrompts = {
  // Learning pattern analysis
  learningPatterns: (userActivity) => `
Analyze this user's learning patterns and provide insights:
${JSON.stringify(userActivity)}

Identify:
1. Most productive learning times
2. Preferred learning methods
3. Common obstacles or drop-off points
4. Strength areas and improvement opportunities

Format as JSON with fields: productiveTimes, preferredMethods, obstacles, strengths, improvements.
`,

  // Goal prioritization
  goalPrioritization: (goals) => `
Help prioritize these learning goals based on dependencies, importance, and feasibility:
${JSON.stringify(goals)}

Provide a prioritized list with reasoning for each ranking.
Consider factors like:
- Prerequisite relationships
- Career/personal impact
- Time investment required
- Current market demand

Format as JSON array with fields: goalId, priority, reasoning, dependencies.
`,

  // Skill gap analysis
  skillGapAnalysis: (currentSkills, targetRole) => `
Analyze the skill gap between current abilities and target role requirements:
Current skills: ${JSON.stringify(currentSkills)}
Target role: ${targetRole}

Identify:
1. Missing critical skills
2. Skills that need improvement
3. Recommended learning order
4. Estimated time to proficiency

Format as JSON with fields: criticalGaps, improvementAreas, learningOrder, timeEstimates.
`
};

export const getAnalysisPrompt = (type, ...args) => {
  const template = analysisPrompts[type];
  return template ? template(...args) : null;
};
