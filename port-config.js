/**
 * Port Configuration for ISP Forwarded Ports
 * This file manages the mapping between services and ISP forwarded ports
 */

// ISP Forwarded Ports Configuration
// Your actual Cox Business router forwarded ports
const ISP_FORWARDED_PORTS = {
  user: process.env.ISP_USER_PORT || '80',      // Kloudy-User: External Port 80
  api: process.env.ISP_API_PORT || '4430',      // Kloudy-API: External Port 4430  
  admin: process.env.ISP_ADMIN_PORT || '8080',  // Kloudy-admin: External Port 8080
};

// Local Development Ports (for local testing)
const LOCAL_PORTS = {
  user: 8913,
  api: 3000,
  admin: 8914,
  mcp: 8080,
  ollama: 11434
};

// Service Port Mapping
const getServicePort = (service, environment = 'local') => {
  if (environment === 'production' || environment === 'online') {
    return ISP_FORWARDED_PORTS[service];
  }
  return LOCAL_PORTS[service];
};

// Get all production ports for firewall configuration
const getProductionPorts = () => {
  return Object.values(ISP_FORWARDED_PORTS).filter(port => 
    port && port !== 'PORT_NUMBER_FOR_USER' && 
    port !== 'PORT_NUMBER_FOR_API' && 
    port !== 'PORT_NUMBER_FOR_ADMIN'
  );
};

// Service bindings for different environments
const getServiceBindings = (environment = 'local') => {
  const ports = environment === 'production' ? ISP_FORWARDED_PORTS : LOCAL_PORTS;
  
  return {
    user_ui: {
      port: ports.user,
      service: 'User Interface',
      description: 'Main user application'
    },
    api: {
      port: ports.api,
      service: 'API Server',
      description: 'Backend API services'
    },
    admin_ui: {
      port: ports.admin,
      service: 'Admin Panel',
      description: 'Administrative interface'
    },
    mcp: {
      port: LOCAL_PORTS.mcp,
      service: 'MCP Service',
      description: 'AI guardrails and processing (local only)'
    },
    ollama: {
      port: LOCAL_PORTS.ollama,
      service: 'Ollama AI',
      description: 'Local AI brain (local only)'
    }
  };
};

module.exports = {
  ISP_FORWARDED_PORTS,
  LOCAL_PORTS,
  getServicePort,
  getProductionPorts,
  getServiceBindings
};
