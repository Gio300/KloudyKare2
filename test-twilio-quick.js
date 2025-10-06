/**
 * Quick Twilio Test - Nevada Medicaid Eligibility
 * Tests the API endpoints directly
 */

const axios = require('axios');

async function testTwilioAPI() {
  console.log('🧪 Testing Twilio API for Nevada Medicaid Eligibility\n');
  
  const testData = {
    phoneNumber: '+17025551234',
    clientName: 'Tobista Kefeni',
    medicaidId: '00002173648'
  };
  
  try {
    // Test 1: Health check
    console.log('🔍 Testing API health...');
    const healthResponse = await axios.get('http://localhost:7010/health');
    console.log('✅ API is running:', healthResponse.data.status);
    
    // Test 2: SMS test
    console.log('\n📱 Testing SMS for Tobista Kefeni...');
    const smsResponse = await axios.post('http://localhost:7010/api/voice/test-eligibility', {
      ...testData,
      testType: 'sms'
    });
    
    if (smsResponse.data.success) {
      console.log('✅ SMS sent successfully!');
      console.log('   Message SID:', smsResponse.data.messageSid);
    } else {
      console.log('❌ SMS failed:', smsResponse.data.error);
    }
    
    // Test 3: Voice call test
    console.log('\n📞 Testing voice call for Tobista Kefeni...');
    const callResponse = await axios.post('http://localhost:7010/api/voice/test-eligibility', {
      ...testData,
      testType: 'call'
    });
    
    if (callResponse.data.success) {
      console.log('✅ Voice call initiated successfully!');
      console.log('   Call SID:', callResponse.data.callSid);
      console.log('   📞 Answer your phone to test the interactive menu!');
    } else {
      console.log('❌ Voice call failed:', callResponse.data.error);
    }
    
    // Test 4: Direct SMS
    console.log('\n📨 Testing direct SMS...');
    const directSmsResponse = await axios.post('http://localhost:7010/api/voice/send-sms', {
      phoneNumber: testData.phoneNumber,
      message: `Hello ${testData.clientName}, this is United Family Caregivers. Your Nevada Medicaid ID ${testData.medicaidId} is being processed for PCS eligibility. Since you are 7 years old, guardian documentation will be required. Please call 833-432-6588 to speak with a representative about your case.`
    });
    
    if (directSmsResponse.data.success) {
      console.log('✅ Direct SMS sent!');
      console.log('   Message SID:', directSmsResponse.data.messageSid);
    } else {
      console.log('❌ Direct SMS failed:', directSmsResponse.data.error);
    }
    
    console.log('\n🎉 Twilio eligibility test completed!');
    console.log('\n📋 Nevada Medicaid Test Results:');
    console.log('   Client: Tobista Kefeni');
    console.log('   DOB: March 2nd, 2017');
    console.log('   Age: 7 years old');
    console.log('   Medicaid ID: 00002173648');
    console.log('   Guardian Required: YES');
    console.log('   Status: Pending eligibility verification');
    
  } catch (error) {
    console.error('❌ Test failed:', error.message);
    if (error.response) {
      console.error('Response:', error.response.data);
    }
  }
}

// Run the test
testTwilioAPI();
