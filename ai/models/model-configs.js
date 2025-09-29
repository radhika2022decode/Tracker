// AI Model Configurations for Learning Path Tracker

export const modelConfigs = {
  // Default model for general suggestions
  default: {
    name: 'llama2:7b',
    temperature: 0.7,
    maxTokens: 1000,
    topP: 0.9,
    use_case: 'general_suggestions'
  },
  
  // Model for code-related suggestions
  code: {
    name: 'codellama:7b',
    temperature: 0.3,
    maxTokens: 1500,
    topP: 0.8,
    use_case: 'code_suggestions'
  },
  
  // Model for quick responses
  quick: {
    name: 'mistral:7b',
    temperature: 0.5,
    maxTokens: 500,
    topP: 0.9,
    use_case: 'quick_responses'
  },
  
  // Model for analysis
  analysis: {
    name: 'llama2:7b',
    temperature: 0.2,
    maxTokens: 2000,
    topP: 0.8,
    use_case: 'progress_analysis'
  }
};

export const getModelConfig = (useCase = 'default') => {
  return modelConfigs[useCase] || modelConfigs.default;
};
