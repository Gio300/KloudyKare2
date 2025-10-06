/**
 * Direct Ollama Test
 * Test your local LLaMA 3.3 connection directly
 */

const axios = require('axios');

async function testOllamaDirectly() {
    console.log('🔍 Testing your local Ollama with LLaMA 3.3...\n');
    
    try {
        // Test connection
        console.log('📡 Connecting to http://127.0.0.1:11434...');
        const modelsResponse = await axios.get('http://127.0.0.1:11434/api/tags', {
            timeout: 5000
        });
        
        console.log('✅ Connected to Ollama successfully!');
        
        const models = modelsResponse.data.models || [];
        console.log(`📋 Found ${models.length} models:`);
        
        models.forEach(model => {
            console.log(`   - ${model.name} (${(model.size / 1024 / 1024 / 1024).toFixed(1)}GB)`);
            if (model.name.includes('llama3.3')) {
                console.log('     ⭐ This is our target model!');
            }
        });
        
        // Test LLaMA 3.3 generation
        const llamaModel = models.find(model => model.name.includes('llama3.3'));
        
        if (llamaModel) {
            console.log('\n🧠 Testing LLaMA 3.3 generation...');
            
            const testPrompt = `You are an AI assistant for United Family Caregivers, a Nevada home care provider. 

A client asks: "What services do you provide for Nevada Medicaid clients?"

Please provide a helpful, professional response about Personal Care Services (PCS) Type 30.`;

            const generateResponse = await axios.post('http://127.0.0.1:11434/api/generate', {
                model: 'llama3.3:latest',
                prompt: testPrompt,
                stream: false,
                options: {
                    temperature: 0.3,
                    num_predict: 200
                }
            }, { timeout: 60000 });
            
            if (generateResponse.data && generateResponse.data.response) {
                console.log('✅ LLaMA 3.3 generation successful!');
                console.log('\n📝 Sample Response:');
                console.log('-------------------');
                console.log(generateResponse.data.response.trim());
                console.log('-------------------');
                console.log(`⏱️  Generation time: ${(generateResponse.data.total_duration / 1000000000).toFixed(2)}s`);
                console.log(`🔤 Tokens generated: ${generateResponse.data.eval_count || 'N/A'}`);
                
                console.log('\n🎉 Your AI brain is ready!');
                console.log('🔗 The API will connect to: http://host.docker.internal:11434');
                
                return true;
            }
        } else {
            console.log('\n❌ LLaMA 3.3 model not found');
            console.log('Available models with "llama" in name:');
            models.filter(m => m.name.includes('llama')).forEach(model => {
                console.log(`   - ${model.name}`);
            });
        }
        
    } catch (error) {
        console.log('❌ Connection failed');
        console.log(`Error: ${error.message}`);
        
        if (error.code === 'ECONNREFUSED') {
            console.log('\n🔧 Make sure Ollama is running:');
            console.log('   ollama serve');
        }
        
        return false;
    }
}

// Run the test
testOllamaDirectly().then(success => {
    if (success) {
        console.log('\n✅ Ready to start Docker containers with AI brain connection!');
    } else {
        console.log('\n❌ Fix Ollama connection before starting containers');
    }
}).catch(error => {
    console.error('Test failed:', error.message);
});
