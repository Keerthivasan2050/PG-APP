const nodemailer = require('nodemailer');
const env = require('../config/env');
const { AppError } = require('../utils/errors');

let customTransportForTest = null;
let cachedTransporter = null;

function setEmailTransportForTest(transportFn) {
  if (env.nodeEnv !== 'test' && process.env.NODE_ENV !== 'test') {
    throw new Error('Test email transport override is allowed only in test environment.');
  }
  customTransportForTest = transportFn;
}

function resetEmailTransportForTest() {
  customTransportForTest = null;
}

function isEmailConfigured() {
  if (typeof customTransportForTest === 'function') {
    return true;
  }
  const hasHost = Boolean(env.email.host);
  const hasSender = Boolean(env.email.from || env.email.user);
  const hasAuth = !env.email.user || Boolean(env.email.pass);
  return hasHost && hasSender && hasAuth;
}

function getEmailStatus() {
  return {
    configured: isEmailConfigured(),
    provider: typeof customTransportForTest === 'function'
      ? 'test_transport'
      : env.email.host
      ? 'smtp'
      : 'not_configured',
  };
}

function getSmtpTransporter() {
  if (cachedTransporter) {
    return cachedTransporter;
  }
  const options = {
    host: env.email.host,
    port: env.email.port,
    secure: env.email.secure,
  };
  if (env.email.user && env.email.pass) {
    options.auth = {
      user: env.email.user,
      pass: env.email.pass,
    };
  }
  cachedTransporter = nodemailer.createTransport(options);
  return cachedTransporter;
}

async function sendPasswordRecoveryEmail({
  to,
  name,
  role,
  otp,
  expiresInMinutes,
  isLegacySetup = false,
}) {
  if (!isEmailConfigured()) {
    throw new AppError(
      'Password recovery email delivery is not configured on this server. Configure SMTP_HOST, SMTP_USER, SMTP_PASS, and SMTP_FROM to enable account recovery.',
      503,
      undefined,
      { code: 'RECOVERY_EMAIL_UNCONFIGURED' }
    );
  }

  const safeName = String(name || 'PG App Member').trim();
  const accountLabel = role === 'owner' ? 'PG Owner' : 'User';
  const fromAddress = env.email.from || env.email.user;
  const subject = isLegacySetup
    ? `${env.appName} — Complete Your Account Password Setup`
    : `${env.appName} — Password Recovery Verification Code`;

  const actionLine = isLegacySetup
    ? `Use the verification code below to set a password for your existing ${accountLabel} account and keep all saved profile data intact:`
    : `Use the verification code below to reset the password for your ${accountLabel} account:`;

  const text = [
    `Hello ${safeName},`,
    '',
    actionLine,
    '',
    `Verification Code: ${otp}`,
    `Expires in: ${expiresInMinutes} minutes`,
    '',
    'If you did not request this, you can safely ignore this email. Your existing password will not change.',
    '',
    `— ${env.appName} (${env.companyName})`,
  ].join('\n');

  const html = `
    <div style="font-family: Arial, sans-serif; max-width: 520px; margin: 0 auto; color: #0F172A;">
      <h2 style="color: #4F46E5; margin-bottom: 8px;">${env.appName} Account Security</h2>
      <p>Hello ${safeName},</p>
      <p>${actionLine}</p>
      <div style="background: #F1F5F9; border: 1px solid #CBD5E1; border-radius: 10px; padding: 16px; text-align: center; margin: 20px 0;">
        <span style="font-size: 28px; font-weight: bold; letter-spacing: 6px; color: #1E293B;">${otp}</span>
      </div>
      <p style="font-size: 13px; color: #475569;">This code expires in <strong>${expiresInMinutes} minutes</strong> and can only be used once. Do not share it with anyone.</p>
      <p style="font-size: 12px; color: #64748B;">If you did not request this recovery email, you can safely ignore it.</p>
      <hr style="border: none; border-top: 1px solid #E2E8F0; margin: 20px 0;" />
      <p style="font-size: 12px; color: #64748B;">${env.appName} • ${env.companyName}</p>
    </div>
  `;

  const message = {
    from: fromAddress,
    to,
    subject,
    text,
    html,
  };

  if (typeof customTransportForTest === 'function') {
    await customTransportForTest({ ...message, otp, isLegacySetup });
    return;
  }

  const transporter = getSmtpTransporter();
  await transporter.sendMail(message);
}

module.exports = {
  isEmailConfigured,
  getEmailStatus,
  sendPasswordRecoveryEmail,
  setEmailTransportForTest,
  resetEmailTransportForTest,
};
