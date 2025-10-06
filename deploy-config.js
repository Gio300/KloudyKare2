/**
 * Deployment Configuration for kloudykare.com
 * SSH Terminal Web Interface
 */

const deploymentConfig = {
  // Server details
  server: {
    host: 'kloudykare.com',
    username: 'kloudykare',
    sshKey: '/home/kloudykare/.ssh/KloudyKare',
    port: 22
  },
  
  // Application configuration
  app: {
    name: 'kloudy-ssh-terminal',
    port: 3000,
    domain: 'kloudykare.com',
    subdomain: 'ssh', // Will be accessible at ssh.kloudykare.com
    ssl: true
  },
  
  // Deployment paths
  paths: {
    local: {
      source: './agent-ui',
      build: './deploy-build'
    },
    remote: {
      base: '/home/kloudykare/apps',
      app: '/home/kloudykare/apps/ssh-terminal',
      nginx: '/etc/nginx/sites-available',
      ssl: '/etc/letsencrypt/live/ssh.kloudykare.com'
    }
  },
  
  // Files to deploy
  files: [
    'integrated-server.js',
    'ssh-terminal.html',
    'package.json',
    'package-lock.json',
    'node_modules/**/*'
  ],
  
  // Environment variables for production
  env: {
    NODE_ENV: 'production',
    PORT: 3000,
    SSH_HOST: 'kloudykare.com',
    SSH_USERNAME: 'kloudykare',
    SSH_PRIVATE_KEY_PATH: '/home/kloudykare/.ssh/KloudyKare',
    SSL_CERT: '/etc/letsencrypt/live/ssh.kloudykare.com/fullchain.pem',
    SSL_KEY: '/etc/letsencrypt/live/ssh.kloudykare.com/privkey.pem'
  },
  
  // PM2 configuration
  pm2: {
    name: 'kloudy-ssh-terminal',
    script: 'integrated-server.js',
    instances: 1,
    exec_mode: 'fork',
    env: {
      NODE_ENV: 'production',
      PORT: 3000
    },
    log_file: '/home/kloudykare/logs/ssh-terminal.log',
    error_file: '/home/kloudykare/logs/ssh-terminal-error.log',
    out_file: '/home/kloudykare/logs/ssh-terminal-out.log'
  },
  
  // Nginx configuration
  nginx: {
    server_name: 'ssh.kloudykare.com',
    proxy_pass: 'http://localhost:3000',
    ssl_certificate: '/etc/letsencrypt/live/ssh.kloudykare.com/fullchain.pem',
    ssl_certificate_key: '/etc/letsencrypt/live/ssh.kloudykare.com/privkey.pem'
  }
};

module.exports = deploymentConfig;
