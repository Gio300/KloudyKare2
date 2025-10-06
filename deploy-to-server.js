/**
 * Deployment Script for kloudykare.com SSH Terminal
 * Uploads and configures the SSH terminal web interface
 */

const { exec, spawn } = require('child_process');
const fs = require('fs');
const path = require('path');
const config = require('./deploy-config');

console.log('🚀 Deploying SSH Terminal to kloudykare.com...\n');

// Step 1: Prepare local build
async function prepareBuild() {
    console.log('1. Preparing build...');
    
    const buildDir = config.paths.local.build;
    const sourceDir = config.paths.local.source;
    
    // Create build directory
    if (!fs.existsSync(buildDir)) {
        fs.mkdirSync(buildDir, { recursive: true });
    }
    
    // Copy files to build directory
    const filesToCopy = [
        'integrated-server.js',
        'ssh-terminal.html',
        'package.json',
        'package-lock.json'
    ];
    
    for (const file of filesToCopy) {
        const sourcePath = path.join(sourceDir, file);
        const destPath = path.join(buildDir, file);
        
        if (fs.existsSync(sourcePath)) {
            fs.copyFileSync(sourcePath, destPath);
            console.log(`   ✅ Copied ${file}`);
        } else {
            console.log(`   ⚠️  File not found: ${file}`);
        }
    }
    
    // Create production package.json
    const packageJson = {
        name: config.app.name,
        version: '1.0.0',
        description: 'SSH Terminal Web Interface for kloudykare.com',
        main: 'integrated-server.js',
        scripts: {
            start: 'node integrated-server.js',
            dev: 'nodemon integrated-server.js',
            pm2: 'pm2 start ecosystem.config.js'
        },
        dependencies: {
            express: '^4.18.2',
            axios: '^1.6.2'
        },
        engines: {
            node: '>=18.0.0'
        }
    };
    
    fs.writeFileSync(
        path.join(buildDir, 'package.json'), 
        JSON.stringify(packageJson, null, 2)
    );
    
    // Create PM2 ecosystem file
    const ecosystemConfig = {
        apps: [{
            name: config.pm2.name,
            script: config.pm2.script,
            instances: config.pm2.instances,
            exec_mode: config.pm2.exec_mode,
            env: config.pm2.env,
            log_file: config.pm2.log_file,
            error_file: config.pm2.error_file,
            out_file: config.pm2.out_file
        }]
    };
    
    fs.writeFileSync(
        path.join(buildDir, 'ecosystem.config.js'),
        `module.exports = ${JSON.stringify(ecosystemConfig, null, 2)};`
    );
    
    console.log('   ✅ Build prepared\n');
}

// Step 2: Upload to server
async function uploadToServer() {
    console.log('2. Uploading to kloudykare.com...');
    
    return new Promise((resolve, reject) => {
        const rsyncCommand = `rsync -avz --delete -e "ssh -i ${config.server.sshKey}" ${config.paths.local.build}/ ${config.server.username}@${config.server.host}:${config.paths.remote.app}/`;
        
        console.log(`   Running: ${rsyncCommand}`);
        
        exec(rsyncCommand, (error, stdout, stderr) => {
            if (error) {
                console.log(`   ❌ Upload failed: ${error.message}`);
                reject(error);
            } else {
                console.log('   ✅ Upload completed');
                console.log(stdout);
                resolve();
            }
        });
    });
}

// Step 3: Install dependencies on server
async function installDependencies() {
    console.log('3. Installing dependencies on server...');
    
    return new Promise((resolve, reject) => {
        const sshCommand = `ssh -i ${config.server.sshKey} ${config.server.username}@${config.server.host} "cd ${config.paths.remote.app} && npm install --production"`;
        
        exec(sshCommand, (error, stdout, stderr) => {
            if (error) {
                console.log(`   ❌ Dependency installation failed: ${error.message}`);
                reject(error);
            } else {
                console.log('   ✅ Dependencies installed');
                console.log(stdout);
                resolve();
            }
        });
    });
}

// Step 4: Configure Nginx
async function configureNginx() {
    console.log('4. Configuring Nginx...');
    
    const nginxConfig = `
server {
    listen 80;
    server_name ${config.nginx.server_name};
    return 301 https://$server_name$request_uri;
}

server {
    listen 443 ssl http2;
    server_name ${config.nginx.server_name};
    
    ssl_certificate ${config.nginx.ssl_certificate};
    ssl_certificate_key ${config.nginx.ssl_certificate_key};
    
    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_ciphers ECDHE-RSA-AES256-GCM-SHA512:DHE-RSA-AES256-GCM-SHA512:ECDHE-RSA-AES256-GCM-SHA384:DHE-RSA-AES256-GCM-SHA384;
    ssl_prefer_server_ciphers off;
    
    location / {
        proxy_pass ${config.nginx.proxy_pass};
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection 'upgrade';
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_cache_bypass $http_upgrade;
    }
}
`;
    
    return new Promise((resolve, reject) => {
        const commands = [
            `ssh -i ${config.server.sshKey} ${config.server.username}@${config.server.host} "sudo mkdir -p ${config.paths.remote.nginx}"`,
            `ssh -i ${config.server.sshKey} ${config.server.username}@${config.server.host} "echo '${nginxConfig}' | sudo tee ${config.paths.remote.nginx}/ssh-terminal"`,
            `ssh -i ${config.server.sshKey} ${config.server.username}@${config.server.host} "sudo ln -sf ${config.paths.remote.nginx}/ssh-terminal /etc/nginx/sites-enabled/"`,
            `ssh -i ${config.server.sshKey} ${config.server.username}@${config.server.host} "sudo nginx -t && sudo systemctl reload nginx"`
        ];
        
        let currentCommand = 0;
        
        function runNextCommand() {
            if (currentCommand >= commands.length) {
                console.log('   ✅ Nginx configured');
                resolve();
                return;
            }
            
            console.log(`   Running: ${commands[currentCommand]}`);
            exec(commands[currentCommand], (error, stdout, stderr) => {
                if (error) {
                    console.log(`   ❌ Nginx configuration failed: ${error.message}`);
                    reject(error);
                } else {
                    console.log('   ✅ Command completed');
                    currentCommand++;
                    runNextCommand();
                }
            });
        }
        
        runNextCommand();
    });
}

// Step 5: Start application with PM2
async function startApplication() {
    console.log('5. Starting application with PM2...');
    
    return new Promise((resolve, reject) => {
        const commands = [
            `ssh -i ${config.server.sshKey} ${config.server.username}@${config.server.host} "cd ${config.paths.remote.app} && pm2 stop ${config.pm2.name} || true"`,
            `ssh -i ${config.server.sshKey} ${config.server.username}@${config.server.host} "cd ${config.paths.remote.app} && pm2 start ecosystem.config.js"`,
            `ssh -i ${config.server.sshKey} ${config.server.username}@${config.server.host} "pm2 save && pm2 startup"`
        ];
        
        let currentCommand = 0;
        
        function runNextCommand() {
            if (currentCommand >= commands.length) {
                console.log('   ✅ Application started');
                resolve();
                return;
            }
            
            console.log(`   Running: ${commands[currentCommand]}`);
            exec(commands[currentCommand], (error, stdout, stderr) => {
                if (error) {
                    console.log(`   ❌ Application start failed: ${error.message}`);
                    reject(error);
                } else {
                    console.log('   ✅ Command completed');
                    console.log(stdout);
                    currentCommand++;
                    runNextCommand();
                }
            });
        }
        
        runNextCommand();
    });
}

// Main deployment function
async function deploy() {
    try {
        await prepareBuild();
        await uploadToServer();
        await installDependencies();
        await configureNginx();
        await startApplication();
        
        console.log('\n🎉 Deployment completed successfully!');
        console.log(`\n🌐 Your SSH Terminal is now available at:`);
        console.log(`   https://ssh.kloudykare.com`);
        console.log(`\n📋 Management commands:`);
        console.log(`   ssh -i ${config.server.sshKey} ${config.server.username}@${config.server.host} "pm2 status"`);
        console.log(`   ssh -i ${config.server.sshKey} ${config.server.username}@${config.server.host} "pm2 logs ${config.pm2.name}"`);
        console.log(`   ssh -i ${config.server.sshKey} ${config.server.username}@${config.server.host} "pm2 restart ${config.pm2.name}"`);
        
    } catch (error) {
        console.log(`\n❌ Deployment failed: ${error.message}`);
        process.exit(1);
    }
}

// Run deployment
deploy();
