/**
 * Test SSH Connection to kloudykare.com
 * This script tests the SSH connection using the generated key
 */

const { exec } = require('child_process');

console.log('🔧 Testing SSH Connection to kloudykare.com...\n');

// Test 1: Check SSH key availability
console.log('1. Checking SSH key...');
const fs = require('fs');
const keyPath = '/home/kloudykare/.ssh/KloudyKare';

if (fs.existsSync(keyPath)) {
    console.log(`   SSH Key: ✅ Found at ${keyPath}`);
    const keyStats = fs.statSync(keyPath);
    console.log(`   Key Size: ${keyStats.size} bytes`);
    console.log(`   Key Modified: ${keyStats.mtime}`);
} else {
    console.log(`   SSH Key: ❌ Not found at ${keyPath}`);
    console.log('   Please ensure the SSH key is properly generated and accessible');
    process.exit(1);
}

// Test 2: Check SSH connection to kloudykare.com
console.log('\n2. Testing SSH connection to kloudykare.com...');
exec(`ssh -o ConnectTimeout=10 -o BatchMode=yes -i ${keyPath} kloudykare@kloudykare.com "echo SSH_TEST_SUCCESS"`, (sshError, sshStdout, sshStderr) => {
    const sshAvailable = !sshError;
    console.log(`   SSH Connection: ${sshAvailable ? '✅ Success' : '❌ Failed'}`);
    
    if (sshError) {
        console.log(`   SSH Error: ${sshError.message}`);
    } else {
        console.log(`   SSH Response: ${sshStdout.trim()}`);
    }
    
    // Test 3: Execute a simple command
    if (sshAvailable) {
        console.log('\n3. Testing command execution...');
        exec(`ssh -o ConnectTimeout=10 -o BatchMode=yes -i ${keyPath} kloudykare@kloudykare.com "pwd && whoami && hostname"`, (cmdError, cmdStdout, cmdStderr) => {
            if (cmdError) {
                console.log(`   Command Error: ${cmdError.message}`);
            } else {
                console.log('   Command Output:');
                console.log(`   ${cmdStdout.trim().split('\n').join('\n   ')}`);
            }
            
            // Summary
            console.log('\n📋 Summary:');
            console.log(`   SSH Key: ✅ Available`);
            console.log(`   SSH Connection: ${sshAvailable ? '✅ Connected' : '❌ Failed'}`);
            console.log(`   Command Execution: ${!cmdError ? '✅ Working' : '❌ Failed'}`);
            
            if (sshAvailable && !cmdError) {
                console.log('\n🎉 SSH Terminal is ready! You can now use:');
                console.log('   http://localhost:8717/ssh-terminal.html');
                console.log('\n🔧 Available endpoints:');
                console.log('   GET  /api/ssh/status - Check connection status');
                console.log('   POST /api/ssh/execute - Execute commands');
                console.log('   GET  /api/ssh/kloudy/status - Server status');
                console.log('   GET  /api/ssh/kloudy/files - List files');
            } else {
                console.log('\n⚠️  Please ensure:');
                if (!sshAvailable) console.log('   - SSH key is properly configured on kloudykare.com');
                if (cmdError) console.log('   - kloudykare.com server is accessible');
                console.log('   - SSH key has proper permissions (600)');
            }
        });
    } else {
        console.log('\n⚠️  SSH connection failed. Please check:');
        console.log('   - SSH key is added to kloudykare.com authorized_keys');
        console.log('   - kloudykare.com server is running and accessible');
        console.log('   - Firewall allows SSH connections on port 22');
    }
});
