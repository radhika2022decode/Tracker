#!/bin/bash

# Learning Path Tracker - AI Setup Script
# This script sets up Ollama and downloads required models

set -e

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

print_status() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Detect OS
detect_os() {
    if [[ "$OSTYPE" == "linux-gnu"* ]]; then
        OS="linux"
    elif [[ "$OSTYPE" == "darwin"* ]]; then
        OS="macos"
    elif [[ "$OSTYPE" == "msys" || "$OSTYPE" == "cygwin" ]]; then
        OS="windows"
    else
        print_error "Unsupported operating system: $OSTYPE"
        exit 1
    fi
    
    print_status "Detected OS: $OS"
}

# Check if Ollama is installed
check_ollama_installed() {
    if command -v ollama &> /dev/null; then
        print_success "Ollama is already installed"
        return 0
    else
        print_status "Ollama is not installed"
        return 1
    fi
}

# Install Ollama
install_ollama() {
    print_status "Installing Ollama..."
    
    case $OS in
        "linux"|"macos")
            curl -fsSL https://ollama.ai/install.sh | sh
            ;;
        "windows")
            print_error "Please install Ollama manually from https://ollama.ai/download"
            print_error "Then run this script again"
            exit 1
            ;;
    esac
    
    print_success "Ollama installed successfully"
}

# Start Ollama service
start_ollama() {
    print_status "Starting Ollama service..."
    
    # Check if Ollama is already running
    if curl -s http://localhost:11434/api/version > /dev/null 2>&1; then
        print_success "Ollama is already running"
        return 0
    fi
    
    # Start Ollama in the background
    case $OS in
        "linux"|"macos")
            ollama serve &
            OLLAMA_PID=$!
            print_status "Ollama started with PID: $OLLAMA_PID"
            ;;
        "windows")
            print_status "Please start Ollama manually"
            ;;
    esac
    
    # Wait for Ollama to start
    print_status "Waiting for Ollama to start..."
    for i in {1..30}; do
        if curl -s http://localhost:11434/api/version > /dev/null 2>&1; then
            print_success "Ollama is running"
            return 0
        fi
        sleep 1
    done
    
    print_error "Ollama failed to start"
    exit 1
}

# Download and install models
install_models() {
    print_status "Installing AI models..."
    
    # List of models to install
    local models=(
        "llama2:7b"
        "codellama:7b"
        "mistral:7b"
    )
    
    # Ask user which models to install
    echo ""
    echo "Available models:"
    echo "1. llama2:7b (General purpose, good for suggestions)"
    echo "2. codellama:7b (Code-focused, good for programming tasks)"
    echo "3. mistral:7b (Fast and efficient, good for quick responses)"
    echo "4. All models (recommended for full functionality)"
    echo ""
    
    read -p "Which models would you like to install? (1-4): " choice
    
    case $choice in
        1)
            selected_models=("llama2:7b")
            ;;
        2)
            selected_models=("codellama:7b")
            ;;
        3)
            selected_models=("mistral:7b")
            ;;
        4)
            selected_models=("${models[@]}")
            ;;
        *)
            print_error "Invalid choice. Installing llama2:7b as default."
            selected_models=("llama2:7b")
            ;;
    esac
    
    # Install selected models
    for model in "${selected_models[@]}"; do
        print_status "Installing model: $model"
        ollama pull "$model"
        print_success "Model $model installed successfully"
    done
    
    
    print_success "All selected models installed"
}

# Test AI functionality
test_ai() {
    print_status "Testing AI functionality..."
    
    # Test basic connection
    if ! curl -s http://localhost:11434/api/version > /dev/null 2>&1; then
        print_error "Cannot connect to Ollama"
        return 1
    fi
    
    # Test model inference
    local test_model="llama2:7b"
    
    print_status "Testing model: $test_model"
    
    local response=$(curl -s -X POST http://localhost:11434/api/generate \
        -H "Content-Type: application/json" \
        -d '{
            "model": "'$test_model'",
            "prompt": "Hello, world!",
            "stream": false
        }')
    
    if [[ $response == *"response"* ]]; then
        print_success "AI model is working correctly"
        return 0
    else
        print_error "AI model test failed"
        return 1
    fi
}

# Create AI configuration files
create_ai_config() {
    print_status "Creating AI configuration files..."
    
    # Create ai directory structure
    mkdir -p ai/{prompts,models,scripts}
    
    # Create model configurations
    cat > ai/models/model-configs.js << 'EOF'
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
EOF
    
    # Create suggestion prompts
    cat > ai/prompts/suggestion-prompts.js << 'EOF'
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
EOF
    
    # Create analysis prompts
    cat > ai/prompts/analysis-prompts.js << 'EOF'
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
EOF
    
    # Create test script
    cat > ai/scripts/test-ai.js << 'EOF'
#!/usr/bin/env node

// Test script for AI functionality
import { modelConfigs, getModelConfig } from '../models/model-configs.js';
import { promptTemplates, getPrompt } from '../prompts/suggestion-prompts.js';

const OLLAMA_URL = process.env.OLLAMA_URL || 'http://localhost:11434';

async function testConnection() {
    try {
        const response = await fetch(`${OLLAMA_URL}/api/version`);
        const data = await response.json();
        console.log('✅ Ollama connection successful:', data.version);
        return true;
    } catch (error) {
        console.error('❌ Ollama connection failed:', error.message);
        return false;
    }
}

async function testModel(modelName) {
    try {
        const response = await fetch(`${OLLAMA_URL}/api/generate`, {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json',
            },
            body: JSON.stringify({
                model: modelName,
                prompt: 'Hello! Please respond with a brief greeting.',
                stream: false
            })
        });
        
        const data = await response.json();
        console.log(`✅ Model ${modelName} test successful`);
        console.log('Response:', data.response?.substring(0, 100) + '...');
        return true;
    } catch (error) {
        console.error(`❌ Model ${modelName} test failed:`, error.message);
        return false;
    }
}

async function testPrompt() {
    const prompt = getPrompt('goalSuggestions', 'Learn React', 'HTML, CSS, JavaScript');
    console.log('📝 Testing prompt generation...');
    console.log('Generated prompt:', prompt.substring(0, 200) + '...');
    return true;
}

async function main() {
    console.log('🧪 Testing AI functionality...\n');
    
    // Test connection
    const connectionOk = await testConnection();
    if (!connectionOk) {
        process.exit(1);
    }
    
    // Test available models
    console.log('\n📋 Available models:');
    Object.entries(modelConfigs).forEach(([key, config]) => {
        console.log(`  - ${key}: ${config.name}`);
    });
    
    // Test default model
    const defaultConfig = getModelConfig();
    console.log(`\n🔬 Testing default model: ${defaultConfig.name}`);
    await testModel(defaultConfig.name);
    
    // Test prompt generation
    console.log('\n📝 Testing prompt generation...');
    await testPrompt();
    
    console.log('\n✅ All tests completed successfully!');
}

main().catch(console.error);
EOF
    
    chmod +x ai/scripts/test-ai.js
    
    print_success "AI configuration files created"
}

# Show help
show_help() {
    echo "Learning Path Tracker - AI Setup Script"
    echo ""
    echo "Usage: $0 [options]"
    echo ""
    echo "Options:"
    echo "  -h, --help          Show this help message"
    echo "  --skip-install      Skip Ollama installation"
    echo "  --skip-models       Skip model installation"
    echo "  --test-only         Only run tests"
    echo "  --model MODEL       Install specific model only"
    echo ""
    echo "Examples:"
    echo "  $0                  # Full AI setup"
    echo "  $0 --skip-install   # Skip Ollama installation"
    echo "  $0 --test-only      # Only test existing setup"
    echo "  $0 --model llama2   # Install specific model"
}

# Main function
main() {
    local skip_install=false
    local skip_models=false
    local test_only=false
    local specific_model=""
    
    # Parse arguments
    while [[ $# -gt 0 ]]; do
        case $1 in
            -h|--help)
                show_help
                exit 0
                ;;
            --skip-install)
                skip_install=true
                shift
                ;;
            --skip-models)
                skip_models=true
                shift
                ;;
            --test-only)
                test_only=true
                shift
                ;;
            --model)
                specific_model="$2"
                shift 2
                ;;
            *)
                print_error "Unknown option: $1"
                show_help
                exit 1
                ;;
        esac
    done
    
    echo "🤖 Learning Path Tracker AI Setup"
    echo "=================================="
    
    detect_os
    
    if [ "$test_only" = true ]; then
        print_status "Running AI tests only..."
        if check_ollama_installed; then
            test_ai
        else
            print_error "Ollama is not installed. Run setup first."
            exit 1
        fi
        exit 0
    fi
    
    # Install Ollama if needed
    if [ "$skip_install" = false ]; then
        if ! check_ollama_installed; then
            install_ollama
        fi
    fi
    
    # Start Ollama service
    start_ollama
    
    # Install models
    if [ "$skip_models" = false ]; then
        if [ -n "$specific_model" ]; then
            print_status "Installing specific model: $specific_model"
            ollama pull "$specific_model"
        else
            install_models
        fi
    fi
    
    # Create configuration files
    create_ai_config
    
    # Test functionality
    test_ai
    
    echo ""
    print_success "AI setup completed successfully!"
    echo ""
    echo "🎯 Next steps:"
    echo "  • Models are ready for use"
    echo "  • Update backend/.env with OLLAMA_URL=http://localhost:11434"
    echo "  • Run 'node ai/scripts/test-ai.js' to test functionality"
    echo "  • Check ai/models/model-configs.js for model settings"
    echo ""
    echo "💡 Tip: Keep Ollama running in the background for best performance"
}

main "$@"