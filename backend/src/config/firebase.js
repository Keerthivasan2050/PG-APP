const fs = require('fs');
const path = require('path');
const { initializeApp, getApps, cert } = require('firebase-admin/app');
const { getMessaging } = require('firebase-admin/messaging');
const env = require('./env');

let initialized = false;
let initStatusCode = 'not_configured';

function initFirebase() {
  if (initialized || getApps().length > 0) {
    initialized = true;
    initStatusCode = 'ready';
    return true;
  }

  try {
    if (env.firebase.serviceAccountPath) {
      const resolved = path.resolve(process.cwd(), env.firebase.serviceAccountPath);
      if (fs.existsSync(resolved)) {
        const serviceAccount = JSON.parse(fs.readFileSync(resolved, 'utf8'));
        initializeApp({
          credential: cert(serviceAccount),
        });
        initialized = true;
        initStatusCode = 'ready';
        return true;
      }
      initStatusCode = 'service_account_missing';
      return false;
    }

    if (
      env.firebase.projectId &&
      env.firebase.clientEmail &&
      env.firebase.privateKey
    ) {
      initializeApp({
        credential: cert({
          projectId: env.firebase.projectId,
          clientEmail: env.firebase.clientEmail,
          privateKey: env.firebase.privateKey,
        }),
      });
      initialized = true;
      initStatusCode = 'ready';
      return true;
    }

    initStatusCode = 'not_configured';
    return false;
  } catch (_err) {
    initStatusCode = 'initialization_failed';
    return false;
  }
}

initFirebase();

function isFirebaseConfigured() {
  return initialized;
}

function getFirebaseStatus() {
  return {
    configured: initialized,
    reason: initialized ? 'ready' : initStatusCode,
  };
}

async function sendMulticastNotification({ tokens, title, body, data = {} }) {
  if (!initialized) {
    return {
      sent: false,
      reason: initStatusCode,
      successCount: 0,
      failureCount: tokens.length,
    };
  }

  if (!tokens || tokens.length === 0) {
    return { sent: false, reason: 'No target tokens', successCount: 0, failureCount: 0 };
  }

  const stringData = Object.fromEntries(
    Object.entries(data).map(([k, v]) => [String(k), String(v)])
  );

  const response = await getMessaging().sendEachForMulticast({
    tokens,
    notification: { title, body },
    data: stringData,
    android: {
      priority: 'high',
      notification: {
        channelId: 'pg_finder_new_pg',
        clickAction: 'FLUTTER_NOTIFICATION_CLICK',
      },
    },
    apns: {
      payload: {
        aps: {
          sound: 'default',
        },
      },
    },
  });

  const invalidTokens = [];
  response.responses.forEach((res, idx) => {
    if (!res.success && res.error) {
      const code = res.error.code || '';
      if (
        code.includes('registration-token-not-registered') ||
        code.includes('invalid-registration-token')
      ) {
        invalidTokens.push(tokens[idx]);
      }
    }
  });

  return {
    sent: true,
    successCount: response.successCount,
    failureCount: response.failureCount,
    invalidTokens,
  };
}

module.exports = {
  isFirebaseConfigured,
  getFirebaseStatus,
  sendMulticastNotification,
};
