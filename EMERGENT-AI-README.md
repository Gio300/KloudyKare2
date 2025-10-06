# KloudyApp - Healthcare Management Platform
## For Emergent AI Integration

### 🎯 **PROJECT OVERVIEW**
KloudyApp is a comprehensive healthcare management platform for United Family Caregivers, built with Docker containers, AI-powered assistance, and phase-gated deployment. The system handles SMS intake, eligibility verification, authorization, billing, and Sandata integration for Medicaid home care services.

### 🏗️ **SYSTEM ARCHITECTURE**

#### **Primary Services (COMPLETE & ACTIVE)**
1. **API Server** (`/api/`) - Port 3000
   - Main backend with all healthcare routes
   - SQLite database for local testing
   - Sandata API integration
   - Twilio SMS handling
   - Complete and functional

2. **Rep Assistant** (`/agent-ui/`) - Port 8080
   - Admin/agent dashboard with AI chat
   - Customer conversation management
   - Notes system
   - Profile management
   - Complete and functional

3. **User UI** (`/user-ui/`) - Port 8913
   - Client login and app interface
   - Authentication system
   - Complete and functional

#### **Secondary Services (PARTIAL/INCOMPLETE)**
- **Admin Panel** (`/admin-ui/`) - Port 8914
  - User management interface
  - Partially complete, authentication bypassed for testing
- **MCP Service** (`/mcp/`) - Port 8080
  - AI guardrails and processing
  - Containerized but not fully integrated
- **Profile Service** (`/profile/`) - Standalone
  - User profile management
  - Basic structure only

### 🖥️ **HARDWARE CONFIGURATION**
- **GPUs**: 2x NVIDIA A5000 GPUs linked by NVLink (NO shared VRAM)
- **Storage**: 11 TB external drive for logs and metadata
- **AI Brain**: Ollama LLaMA 3.3 running locally on port 11434
- **Memory**: Docker containers for all dependencies

### 🌐 **DNS & HOSTING**
- **Primary Domain**: kloudykare.com
- **Admin Panel**: kloudy.ai/admin (planned)
- **Current Hosting**: Local development + VPS deployment capability
- **Target Hosting**: Emergent AI platform with local GPU backup

### 🔑 **API CREDENTIALS & CONFIGURATION**

#### **Sandata API (TESTING SANDBOX)**
```javascript
SANDATA_CLIENT_ID: "your_sandata_client_id"
SANDATA_CLIENT_SECRET: "your_sandata_client_secret"
SANDATA_BASE_URL: "https://api.sandata.com/v1"
SANDATA_ENVIRONMENT: "sandbox" // Use sandbox for testing
```

#### **Twilio SMS Integration**
```javascript
TWILIO_ACCOUNT_SID: "your_twilio_account_sid"
TWILIO_AUTH_TOKEN: "your_twilio_auth_token"
TWILIO_SMS_NUMBER: "+1234567890" // Your Twilio phone number
```

#### **Database Configuration**
- **Local Testing**: SQLite (`kloudy_testing.db`)
- **Production**: PostgreSQL (containerized)
- **Redis**: For caching and session management

### 🚀 **DEPLOYMENT PORTS**
- **API**: 3000 (local), 4430 (production)
- **Rep Assistant**: 8080
- **User UI**: 8913 (local), 8717 (production)
- **Admin**: 8914
- **Ollama AI**: 11434

### 🤖 **AI INTEGRATION REQUIREMENTS**

#### **Primary AI (Local Ollama)**
- **Model**: LLaMA 3.3:latest
- **Port**: 11434
- **Fallback Strategy**: Multiple fail attempts → Email johnny@alorosai.com → Manual approval for Emergent AI switch

#### **Emergent AI Integration**
- **Role**: Backup AI service
- **Activation**: Only after multiple local AI failures
- **Approval Process**: Email notification to johnny@alorosai.com
- **Dashboard Control**: Manual switch through admin dashboard

### 📋 **COMPLETE FEATURES**
✅ SMS intake system
✅ User authentication
✅ Profile management
✅ Sandata API integration
✅ Twilio webhook handling
✅ Rep assistant chat interface
✅ Notes system
✅ Customer conversation management
✅ Docker containerization
✅ Health check endpoints
✅ CORS configuration
✅ Rate limiting
✅ Logging system

### ⚠️ **INCOMPLETE/NOT USED FEATURES**
❌ Full admin panel authentication
❌ Complete MCP integration
❌ Production database migrations
❌ Email notification system
❌ Advanced audit logging
❌ Multi-tenant support
❌ Advanced billing calculations
❌ Document generation
❌ Advanced reporting

### 🔧 **STARTUP COMMANDS**
```bash
# Start all services locally
./start-local-test.bat

# Individual services
cd api && PORT=3000 node index.js
cd agent-ui && PORT=8080 node integrated-server.js
cd user-ui && PORT=8913 node integrated-server.js
```

### 📁 **KEY FILES**
- `start-local-test.bat` - Main startup script
- `api/index.js` - Main API server
- `agent-ui/integrated-server.js` - Rep assistant server
- `user-ui/integrated-server.js` - User interface server
- `api/src/routes/sandata.js` - Sandata integration
- `port-config.js` - Port management
- `docker/compose.testing.yml` - Docker configuration

### 🎯 **FOR EMERGENT AI**
1. **Primary Focus**: API server (port 3000) and Rep Assistant (port 8080)
2. **Database**: Use SQLite for testing, PostgreSQL for production
3. **AI Fallback**: Implement email notification system for AI switching
4. **GPU Usage**: Utilize local NVIDIA A5000 GPUs primarily
5. **Contact**: johnny@alorosai.com for approvals and issues

### 🔐 **SECURITY NOTES**
- Authentication is currently bypassed for testing
- Use HTTPS in production
- Implement proper JWT token management
- Secure API keys in environment variables
- Enable CORS only for trusted domains

### 📞 **SUPPORT CONTACTS**
- **Primary**: johnny@alorosai.com
- **Domain**: kloudykare.com
- **Backup AI**: Emergent AI platform
- **Local AI**: Ollama LLaMA 3.3

---
**Last Updated**: September 30, 2025
**Version**: 1.0.0
**Status**: Testing Phase - Core Features Complete
