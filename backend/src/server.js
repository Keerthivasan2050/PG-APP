const fs = require('fs');
const path = require('path');
const env = require('./config/env');
const { connectDB, disconnectDB } = require('./config/db');
const createApp = require('./app');

const PID_FILE = path.resolve(process.cwd(), '.pg_app_backend.pid');

let activeServer = null;
let isShuttingDown = false;
let ownsPidFile = false;

function isProcessRunning(pid) {
  if (!Number.isInteger(pid) || pid <= 0 || pid === process.pid) return false;
  try {
    process.kill(pid, 0);
    return true;
  } catch (err) {
    return err.code === 'EPERM';
  }
}

function acquirePidLock() {
  try {
    if (fs.existsSync(PID_FILE)) {
      const existingPid = parseInt(fs.readFileSync(PID_FILE, 'utf8').trim(), 10);
      if (isProcessRunning(existingPid)) {
        throw new Error(
          `Another PG App backend instance (PID ${existingPid}) is already running. Stop it before starting a duplicate process.`
        );
      }
      fs.unlinkSync(PID_FILE);
    }
    fs.writeFileSync(PID_FILE, String(process.pid), { flag: 'wx' });
    ownsPidFile = true;
  } catch (err) {
    if (err.code === 'EEXIST') {
      throw new Error('Another PG App backend startup is already in progress.');
    }
    throw err;
  }
}

function releasePidLock() {
  if (!ownsPidFile) return;
  try {
    if (fs.existsSync(PID_FILE)) {
      const pidInFile = parseInt(fs.readFileSync(PID_FILE, 'utf8').trim(), 10);
      if (pidInFile === process.pid) {
        fs.unlinkSync(PID_FILE);
      }
    }
  } catch (_) {}
  ownsPidFile = false;
}

async function shutdown(signal) {
  if (isShuttingDown) return;
  isShuttingDown = true;
  console.log(`\n[${env.appName}] Received ${signal}, shutting down gracefully...`);
  const forceTimer = setTimeout(() => {
    releasePidLock();
    process.exit(1);
  }, 10000);
  forceTimer.unref();

  if (activeServer) {
    activeServer.close(async () => {
      await disconnectDB().catch(() => {});
      releasePidLock();
      process.exit(0);
    });
  } else {
    await disconnectDB().catch(() => {});
    releasePidLock();
    process.exit(0);
  }
}

async function startServer() {
  try {
    if (!env.isProd) {
      acquirePidLock();
    }
    await connectDB();
    const app = createApp();
    const server = app.listen(
      { port: env.port, host: env.host, exclusive: true },
      () => {
        console.log(
          `[${env.appName}] Server running on http://${env.host}:${env.port} (${env.nodeEnv})`
        );
      }
    );

    activeServer = server;
    server.keepAliveTimeout = 65000;
    server.headersTimeout = 66000;

    server.on('error', async (err) => {
      if (err.code === 'EADDRINUSE') {
        console.error(
          `[Startup Error] Port ${env.port} on ${env.host} is already in use. Stop duplicate backend instances before starting a new one.`
        );
      } else {
        console.error('[Server Error]', err.message);
      }
      await disconnectDB().catch(() => {});
      releasePidLock();
      process.exit(1);
    });

    process.on('SIGINT', () => shutdown('SIGINT'));
    process.on('SIGTERM', () => shutdown('SIGTERM'));
    process.on('exit', releasePidLock);
    process.on('unhandledRejection', (reason) => {
      console.error(
        '[Unhandled Rejection]',
        reason instanceof Error ? reason.message : String(reason)
      );
    });
    process.on('uncaughtException', (err) => {
      console.error('[Uncaught Exception]', err.message);
      shutdown('uncaughtException');
    });

    return server;
  } catch (err) {
    console.error('[Startup Error]', err.message);
    releasePidLock();
    process.exit(1);
  }
}

if (require.main === module) {
  startServer();
}

module.exports = { startServer };
