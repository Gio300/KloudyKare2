const express = require('express');
const { createProxyMiddleware } = require('http-proxy-middleware');
const path = require('path');

const app = express();
const PORT = 8717;

// Serve static files
app.use(express.static('/home/kloudykare/public_html'));

// Proxy AI chat requests to your local system
app.use('/api/chat', createProxyMiddleware({
  target: 'http://YOUR_LOCAL_IP:8717', // Replace with your actual local IP
  changeOrigin: true,
  timeout: 30000,
  onError: (err, req, res) => {
    console.error('Proxy error:', err.message);
    res.status(503).json({ error: 'AI service temporarily unavailable' });
  }
}));

// Health check
app.get('/health', (req, res) => {
  res.json({ 
    status: 'healthy', 
    service: 'Kloudy Proxy',
    timestamp: new Date().toISOString()
  });
});

app.listen(PORT, '127.0.0.1', () => {
  console.log(`Kloudy Proxy running on 127.0.0.1:${PORT}`);
});





