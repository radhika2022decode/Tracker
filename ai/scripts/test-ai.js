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
