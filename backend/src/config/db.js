const mongoose = require('mongoose');
const env = require('./env');

let listenersAttached = false;

function isAtlasConnectionString(uri) {
  return typeof uri === 'string' && /^mongodb\+srv:\/\//i.test(uri.trim());
}

function attachDbListeners() {
  if (listenersAttached) return;
  listenersAttached = true;

  mongoose.connection.on('error', (err) => {
    if (env.nodeEnv !== 'test') {
      console.error('[MongoDB Error]', err.message);
    }
  });

  mongoose.connection.on('disconnected', () => {
    if (env.nodeEnv !== 'test') {
      console.warn('[MongoDB] Connection lost; awaiting auto-reconnect...');
    }
  });

  mongoose.connection.on('reconnected', () => {
    if (env.nodeEnv !== 'test') {
      console.log('[MongoDB] Reconnected successfully.');
    }
  });
}

async function connectDB(uri = env.mongodbUri) {
  if (mongoose.connection.readyState === 1) {
    return mongoose.connection;
  }

  mongoose.set('strictQuery', true);
  attachDbListeners();

  const conn = await mongoose.connect(uri, {
    serverSelectionTimeoutMS: 10000,
    socketTimeoutMS: 45000,
    maxPoolSize: 10,
    minPoolSize: 1,
  });

  if (env.nodeEnv !== 'test') {
    const driverType = isAtlasConnectionString(uri) ? 'MongoDB Atlas' : 'MongoDB';
    console.log(`[${driverType}] Connected: ${conn.connection.host}/${conn.connection.name}`);
  }
  return conn.connection;
}

async function disconnectDB() {
  if (mongoose.connection.readyState !== 0) {
    await mongoose.disconnect();
  }
}

function getDbStatus() {
  const states = {
    0: 'disconnected',
    1: 'connected',
    2: 'connecting',
    3: 'disconnecting',
  };
  return {
    connected: mongoose.connection.readyState === 1,
    state: states[mongoose.connection.readyState] || 'unknown',
    name: mongoose.connection.name || null,
  };
}

module.exports = {
  connectDB,
  disconnectDB,
  getDbStatus,
  isAtlasConnectionString,
};
