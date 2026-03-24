const bcrypt = require('bcrypt');

const User = require('../models/User');
const HttpError = require('../utils/httpError');

function normalizeEmail(email) {
  return email.toLowerCase().trim();
}

function buildAuthUser(user) {
  return {
    userId: user._id.toString(),
    email: user.email,
    name: user.name || '',
    role: user.role || 'user',
  };
}

async function getUserByIdOrThrow(userId) {
  const user = await User.findById(userId);

  if (!user) {
    throw new HttpError(404, 'User not found');
  }

  return user;
}

async function registerUser({ name = '', email, password }) {
  const normalizedEmail = normalizeEmail(email);
  const existingUser = await User.findOne({ email: normalizedEmail });

  if (existingUser) {
    throw new HttpError(400, 'User already exists');
  }

  const hashedPassword = await bcrypt.hash(password, 10);

  return User.create({
    name: typeof name === 'string' ? name.trim() : '',
    email: normalizedEmail,
    password: hashedPassword,
  });
}

async function loginUser({ email, password }) {
  const normalizedEmail = normalizeEmail(email);
  const user = await User.findOne({ email: normalizedEmail });

  if (!user) {
    throw new HttpError(404, 'User not found');
  }

  const isMatch = await bcrypt.compare(password, user.password);
  if (!isMatch) {
    throw new HttpError(401, 'Invalid password');
  }

  return user;
}

async function getUserByRefreshTokenHash(refreshTokenHash) {
  const user = await User.findOne({ refreshTokenHash });

  if (!user) {
    throw new HttpError(401, 'Invalid refresh token');
  }

  return user;
}

async function persistRefreshTokenSession(user, refreshSession) {
  user.refreshTokenHash = refreshSession.refreshTokenHash;
  user.refreshTokenExpiresAt = refreshSession.refreshTokenExpiresAt;
  await user.save();
  return user;
}

async function clearRefreshTokenSession(user) {
  user.refreshTokenHash = null;
  user.refreshTokenExpiresAt = null;
  await user.save();
  return user;
}

module.exports = {
  buildAuthUser,
  clearRefreshTokenSession,
  getUserByIdOrThrow,
  getUserByRefreshTokenHash,
  loginUser,
  persistRefreshTokenSession,
  registerUser,
};
