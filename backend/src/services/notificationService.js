const PgListing = require('../models/PgListing');
const DeviceToken = require('../models/DeviceToken');
const Notification = require('../models/Notification');
const { sendMulticastNotification, isFirebaseConfigured } = require('../config/firebase');

async function notifyUsersOfNewPg(pg) {
  if (!pg || pg.status !== 'published') {
    return { skipped: true, reason: 'PG is not published' };
  }

  // Atomic check-and-set to strictly prevent duplicate notifications on edits
  const claimed = await PgListing.findOneAndUpdate(
    { _id: pg._id, newPgNotificationSent: false },
    { $set: { newPgNotificationSent: true } },
    { returnDocument: 'after' }
  );

  if (!claimed) {
    return { skipped: true, reason: 'Notification already dispatched for this PG' };
  }

  const title = 'New PG Added!';
  const locality = claimed.address?.locality || claimed.address?.city || claimed.address?.district || 'Tamil Nadu';
  const minRentFormatted = Number(claimed.minRent).toLocaleString('en-IN');
  const body = `New PG Added! Discover a new PG in ${locality} starting from ₹${minRentFormatted}.`;

  const activeTokens = await DeviceToken.find({
    role: 'user',
    active: true,
  }).select('token');

  const tokens = activeTokens.map((d) => d.token);
  let delivery = {
    sent: false,
    successCount: 0,
    failureCount: 0,
    invalidTokens: [],
  };

  if (tokens.length > 0 && isFirebaseConfigured()) {
    delivery = await sendMulticastNotification({
      tokens,
      title,
      body,
      data: {
        type: 'NEW_PG',
        pgId: claimed._id.toString(),
        locality,
        minRent: String(claimed.minRent),
      },
    });

    if (delivery.invalidTokens && delivery.invalidTokens.length > 0) {
      await DeviceToken.updateMany(
        { token: { $in: delivery.invalidTokens } },
        { $set: { active: false } }
      );
    }
  }

  const record = await Notification.create({
    targetRole: 'user',
    type: 'NEW_PG',
    title,
    body,
    data: {
      pgId: claimed._id.toString(),
      locality,
      minRent: claimed.minRent,
    },
    deliveryStats: {
      attempted: tokens.length,
      succeeded: delivery.successCount || 0,
      failed: delivery.failureCount || 0,
      provider: isFirebaseConfigured() ? 'fcm' : 'fcm-unconfigured-logged',
    },
  });

  return {
    skipped: false,
    notificationId: record._id.toString(),
    fcmConfigured: isFirebaseConfigured(),
    attemptedTokens: tokens.length,
    delivery,
  };
}

module.exports = {
  notifyUsersOfNewPg,
};
