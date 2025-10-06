/**
 * SMS Intake State Machine for United Family Caregivers
 * Handles Nevada Medicaid PCS intake flow through SMS
 */

const express = require('express');
const twilio = require('twilio');
const axios = require('axios');
const sqlite3 = require('sqlite3').verbose();

const app = express();
const PORT = 7013;

// Initialize database
const db = new sqlite3.Database('./sms_intake.db');

// Create tables
db.serialize(() => {
  db.run(`CREATE TABLE IF NOT EXISTS intake_profiles (
    id TEXT PRIMARY KEY,
    phone TEXT UNIQUE,
    state TEXT DEFAULT 'START',
    patient_name TEXT,
    patient_phone TEXT,
    patient_email TEXT,
    zip_code TEXT,
    medicaid_id TEXT,
    has_medicaid BOOLEAN,
    has_waiver BOOLEAN,
    caregiver_name TEXT,
    caregiver_relationship TEXT,
    caregiver_phone TEXT,
    eligibility_status TEXT,
    created_at TEXT DEFAULT CURRENT_TIMESTAMP,
    updated_at TEXT DEFAULT CURRENT_TIMESTAMP,
    conversation_log TEXT
  )`);
});

// State machine transitions
const SMS_STATES = {
  START: 'CONTACT',
  CONTACT: 'MEDICAID', 
  MEDICAID: 'WAIVER',
  WAIVER: 'CAREGIVER',
  CAREGIVER: 'PROFILE',
  PROFILE: 'ROUTE',
  ROUTE: 'DONE'
};

// SMS response templates
const SMS_RESPONSES = {
  CONSENT_OPENER: "NV Care Solutions dba United Family Caregivers: By replying you agree to receive SMS about PCS intake. Msg/data rates may apply. Reply STOP to opt out. Who is the patient? Reply with full name and phone. Email optional.",
  
  CONTACT_CONFIRM: "Got it. Patient: {name}. Phone: {phone}. Next: Please provide the Nevada Medicaid ID. If no Medicaid, reply 'no Medicaid'.",
  
  NO_MEDICAID: "We created your profile so we can help. Medicaid is required for PCS. We can guide you to apply and request a PCS waiver. You can speak with a representative at 844-432-6588. Questions now? If not, we'll pause here.",
  
  WAIVER_CHECK: "Thanks. Do you already have a PCS waiver? Reply YES or NO/UNSURE.",
  
  NO_WAIVER: "Profile saved. A PCS waiver is required. A representative can help start the waiver and prep you for the interview. Call 844-432-6588 when ready.",
  
  CAREGIVER_REQUEST: "Great. Please share the caregiver/representative's full name, relationship to the patient, and phone.",
  
  ROUTE_TO_REP: "Thanks. Your profile is ready. To proceed, call 844-432-6588. Our rep will join you and three-way the Medicaid interview line 800-525-2395 (Mon–Fri 8am–5pm). During the call, choose NV Care Solutions as your provider. If not approved, contact us to start an appeal.",
  
  ADVANCE_PROMPT: "I can help with that. {answer} Now, {next_step}"
};

// Middleware
app.use(express.urlencoded({ extended: false }));
app.use(express.json());

/**
 * Twilio SMS Webhook
 */
app.post('/sms-webhook', async (req, res) => {
  try {
    const { From: fromPhone, Body: messageBody, MessageSid: messageSid } = req.body;
    
    console.log('📱 SMS received', { from: fromPhone, message: messageBody.substring(0, 50) });
    
    // Get or create profile
    const profile = await getOrCreateProfile(fromPhone);
    
    // Process message through state machine
    const response = await processIntakeMessage(profile, messageBody);
    
    // Update profile state
    await updateProfile(profile.id, response.updates);
    
    // Log conversation
    await logConversation(profile.id, messageBody, response.reply);
    
    // Send TwiML response
    const twiml = new twilio.twiml.MessagingResponse();
    twiml.message(response.reply);
    
    console.log('✅ SMS response sent', { to: fromPhone, state: response.newState });
    
    res.type('text/xml');
    res.send(twiml.toString());
    
  } catch (error) {
    console.error('❌ SMS processing failed', { error: error.message });
    
    const twiml = new twilio.twiml.MessagingResponse();
    twiml.message('Sorry, we\'re experiencing technical difficulties. Please call 844-432-6588 for assistance.');
    
    res.type('text/xml');
    res.send(twiml.toString());
  }
});

/**
 * Get or create intake profile
 */
function getOrCreateProfile(phone) {
  return new Promise((resolve, reject) => {
    db.get('SELECT * FROM intake_profiles WHERE phone = ?', [phone], (err, row) => {
      if (err) {
        reject(err);
      } else if (row) {
        resolve(row);
      } else {
        // Create new profile
        const profileId = `profile_${Date.now()}_${Math.random().toString(36).substr(2, 9)}`;
        
        db.run(`INSERT INTO intake_profiles (id, phone, state) VALUES (?, ?, 'START')`, 
          [profileId, phone], function(err) {
            if (err) {
              reject(err);
            } else {
              resolve({ id: profileId, phone, state: 'START' });
            }
          });
      }
    });
  });
}

/**
 * Process message through intake state machine
 */
async function processIntakeMessage(profile, message) {
  const currentState = profile.state || 'START';
  
  console.log('🔄 Processing state:', currentState, 'Message:', message.substring(0, 30));
  
  switch (currentState) {
    case 'START':
      return {
        reply: SMS_RESPONSES.CONSENT_OPENER,
        newState: 'CONTACT',
        updates: { state: 'CONTACT' }
      };
      
    case 'CONTACT':
      const contactInfo = extractContactInfo(message);
      
      if (contactInfo.name && contactInfo.phone) {
        return {
          reply: SMS_RESPONSES.CONTACT_CONFIRM
            .replace('{name}', contactInfo.name)
            .replace('{phone}', contactInfo.phone),
          newState: 'MEDICAID',
          updates: {
            state: 'MEDICAID',
            patient_name: contactInfo.name,
            patient_phone: contactInfo.phone,
            patient_email: contactInfo.email,
            zip_code: contactInfo.zip
          }
        };
      } else {
        return {
          reply: "I need the patient's full name and phone number. Please provide both in your next message.",
          newState: 'CONTACT',
          updates: {}
        };
      }
      
    case 'MEDICAID':
      if (message.toLowerCase().includes('no medicaid')) {
        return {
          reply: SMS_RESPONSES.NO_MEDICAID,
          newState: 'DONE',
          updates: {
            state: 'DONE',
            has_medicaid: false,
            eligibility_status: 'ineligible_medicaid'
          }
        };
      } else {
        const medicaidId = extractMedicaidId(message);
        if (medicaidId) {
          return {
            reply: SMS_RESPONSES.WAIVER_CHECK,
            newState: 'WAIVER',
            updates: {
              state: 'WAIVER',
              medicaid_id: medicaidId,
              has_medicaid: true
            }
          };
        } else {
          return {
            reply: "Please provide your Nevada Medicaid ID number, or reply 'no Medicaid' if you don't have one.",
            newState: 'MEDICAID',
            updates: {}
          };
        }
      }
      
    case 'WAIVER':
      const hasWaiver = message.toLowerCase().includes('yes');
      const noWaiver = message.toLowerCase().includes('no') || message.toLowerCase().includes('unsure');
      
      if (noWaiver) {
        return {
          reply: SMS_RESPONSES.NO_WAIVER,
          newState: 'DONE',
          updates: {
            state: 'DONE',
            has_waiver: false,
            eligibility_status: 'needs_waiver'
          }
        };
      } else if (hasWaiver) {
        return {
          reply: SMS_RESPONSES.CAREGIVER_REQUEST,
          newState: 'CAREGIVER',
          updates: {
            state: 'CAREGIVER',
            has_waiver: true
          }
        };
      } else {
        return {
          reply: "Do you have a PCS waiver? Please reply YES or NO/UNSURE.",
          newState: 'WAIVER',
          updates: {}
        };
      }
      
    case 'CAREGIVER':
      const caregiverInfo = extractCaregiverInfo(message);
      
      if (caregiverInfo.name && caregiverInfo.phone) {
        return {
          reply: SMS_RESPONSES.ROUTE_TO_REP,
          newState: 'DONE',
          updates: {
            state: 'DONE',
            caregiver_name: caregiverInfo.name,
            caregiver_relationship: caregiverInfo.relationship,
            caregiver_phone: caregiverInfo.phone,
            eligibility_status: 'eligible_candidate'
          }
        };
      } else {
        return {
          reply: "I need the caregiver's full name, relationship to patient, and phone number. Please provide all three.",
          newState: 'CAREGIVER',
          updates: {}
        };
      }
      
    case 'DONE':
      // Handle questions after intake is complete
      const answer = await askKloudy(message, profile);
      return {
        reply: `${answer} Your profile is complete. For next steps, call 844-432-6588.`,
        newState: 'DONE',
        updates: {}
      };
      
    default:
      return {
        reply: SMS_RESPONSES.CONSENT_OPENER,
        newState: 'CONTACT',
        updates: { state: 'CONTACT' }
      };
  }
}

/**
 * Extract contact information from message
 */
function extractContactInfo(message) {
  const info = {};
  
  // Name extraction (basic patterns)
  const namePatterns = [
    /(?:patient|name|i'm|im)\s+(?:is\s+)?([a-zA-Z\s]{2,50})/i,
    /^([a-zA-Z\s]{2,50})\s+\d{3}/,  // Name followed by phone
    /^([a-zA-Z\s]{2,50})$/  // Just name
  ];
  
  for (const pattern of namePatterns) {
    const match = message.match(pattern);
    if (match) {
      info.name = match[1].trim();
      break;
    }
  }
  
  // Phone extraction
  const phoneMatch = message.match(/(\d{3}[-.]?\d{3}[-.]?\d{4})/);
  if (phoneMatch) {
    info.phone = phoneMatch[1].replace(/[-\.]/g, '');
  }
  
  // Email extraction
  const emailMatch = message.match(/([a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,})/);
  if (emailMatch) {
    info.email = emailMatch[1];
  }
  
  // ZIP extraction
  const zipMatch = message.match(/\b(\d{5})\b/);
  if (zipMatch) {
    info.zip = zipMatch[1];
  }
  
  return info;
}

/**
 * Extract Nevada Medicaid ID
 */
function extractMedicaidId(message) {
  const patterns = [
    /(?:medicaid|id)\s*:?\s*([a-zA-Z0-9]{8,15})/i,
    /\b([a-zA-Z0-9]{8,15})\b/
  ];
  
  for (const pattern of patterns) {
    const match = message.match(pattern);
    if (match) {
      return match[1];
    }
  }
  
  return null;
}

/**
 * Extract caregiver information
 */
function extractCaregiverInfo(message) {
  const info = {};
  
  // Name (first part before relationship/phone)
  const nameMatch = message.match(/^([a-zA-Z\s]{2,50})/);
  if (nameMatch) {
    info.name = nameMatch[1].trim();
  }
  
  // Relationship keywords
  const relationships = ['mother', 'father', 'son', 'daughter', 'spouse', 'wife', 'husband', 'sister', 'brother', 'friend', 'representative'];
  for (const rel of relationships) {
    if (message.toLowerCase().includes(rel)) {
      info.relationship = rel;
      break;
    }
  }
  
  // Phone extraction
  const phoneMatch = message.match(/(\d{3}[-.]?\d{3}[-.]?\d{4})/);
  if (phoneMatch) {
    info.phone = phoneMatch[1].replace(/[-\.]/g, '');
  }
  
  return info;
}

/**
 * Ask Kloudy AI for help with questions
 */
async function askKloudy(message, profile) {
  try {
    const contextPrompt = `You are Kloudy, AI assistant for United Family Caregivers (Nevada PCS Provider Type 30).

CONTEXT: Client has completed intake. Profile status: ${profile.eligibility_status}
PATIENT: ${profile.patient_name}
MEDICAID: ${profile.has_medicaid ? 'Yes' : 'No'}
WAIVER: ${profile.has_waiver ? 'Yes' : 'No'}

QUESTION: ${message}

Provide a brief, helpful answer (under 50 words) about Nevada Medicaid PCS services, then remind them to call 844-432-6588 for next steps.`;

    const response = await axios.post('http://127.0.0.1:11434/api/generate', {
      model: 'llama3.3:latest',
      prompt: contextPrompt,
      stream: false,
      options: {
        temperature: 0.2,
        num_predict: 60,
        num_gpu: 99
      }
    });

    return response.data.response?.trim() || "I can help with that.";
  } catch (error) {
    return "I can help with PCS services.";
  }
}

/**
 * Update profile in database
 */
function updateProfile(profileId, updates) {
  return new Promise((resolve, reject) => {
    const fields = Object.keys(updates);
    if (fields.length === 0) return resolve();
    
    const setClause = fields.map(field => `${field} = ?`).join(', ');
    const values = fields.map(field => updates[field]);
    values.push(profileId);
    
    db.run(`UPDATE intake_profiles SET ${setClause}, updated_at = CURRENT_TIMESTAMP WHERE id = ?`, 
      values, function(err) {
        if (err) reject(err);
        else resolve();
      });
  });
}

/**
 * Log conversation
 */
function logConversation(profileId, inbound, outbound) {
  return new Promise((resolve, reject) => {
    const logEntry = JSON.stringify({
      timestamp: new Date().toISOString(),
      inbound: inbound.substring(0, 100), // Truncate for privacy
      outbound: outbound.substring(0, 100)
    });
    
    db.run(`UPDATE intake_profiles 
      SET conversation_log = COALESCE(conversation_log, '') || ? || char(10)
      WHERE id = ?`, [logEntry, profileId], function(err) {
        if (err) reject(err);
        else resolve();
      });
  });
}

/**
 * Get profile for agent dashboard
 */
app.get('/api/profile/:phone', (req, res) => {
  const { phone } = req.params;
  
  db.get('SELECT * FROM intake_profiles WHERE phone = ?', [phone], (err, row) => {
    if (err) {
      res.status(500).json({ error: err.message });
    } else if (row) {
      res.json({
        success: true,
        profile: row,
        eligibilityStatus: row.eligibility_status,
        currentState: row.state
      });
    } else {
      res.status(404).json({ error: 'Profile not found' });
    }
  });
});

/**
 * List all profiles for agent dashboard
 */
app.get('/api/profiles', (req, res) => {
  db.all(`SELECT id, phone, patient_name, medicaid_id, eligibility_status, state, created_at 
    FROM intake_profiles ORDER BY updated_at DESC LIMIT 100`, (err, rows) => {
    if (err) {
      res.status(500).json({ error: err.message });
    } else {
      res.json({
        success: true,
        profiles: rows,
        total: rows.length
      });
    }
  });
});

app.get('/health', (req, res) => {
  res.json({
    status: 'healthy',
    service: 'sms-intake-engine',
    states: Object.keys(SMS_STATES)
  });
});

app.listen(PORT, () => {
  console.log(`📱 SMS Intake Engine running on port ${PORT}`);
  console.log(`📞 Twilio webhook: http://your-domain:${PORT}/sms-webhook`);
  console.log(`👥 Agent API: http://localhost:${PORT}/api/profiles`);
});
