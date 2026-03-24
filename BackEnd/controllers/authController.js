const {
  buildRefreshTokenSession,
  hashRefreshToken,
  signAuthToken,
} = require('../middleware/auth');
const HttpError = require('../utils/httpError');
const {
  buildAuthUser,
  clearRefreshTokenSession,
  getUserByIdOrThrow,
  getUserByRefreshTokenHash,
  loginUser,
  persistRefreshTokenSession,
  registerUser,
} = require('../services/userService');

async function buildAuthResponse(user) {
  const refreshSession = buildRefreshTokenSession();
  await persistRefreshTokenSession(user, refreshSession);

  return {
    token: signAuthToken(user),
    refreshToken: refreshSession.refreshToken,
    user: buildAuthUser(user),
  };
}

async function register(req, res) {
  const user = await registerUser(req.body || {});
  const auth = await buildAuthResponse(user);

  res.status(201).json({
    message: 'Registration successful',
    ...auth,
  });
}

async function login(req, res) {
  const user = await loginUser(req.body || {});
  const auth = await buildAuthResponse(user);

  res.status(200).json({
    message: 'Login successful',
    ...auth,
  });
}

async function refresh(req, res) {
  const refreshToken = req.body?.refreshToken;
  const refreshTokenHash = hashRefreshToken(refreshToken);
  const user = await getUserByRefreshTokenHash(refreshTokenHash);

  if (!user.refreshTokenExpiresAt || user.refreshTokenExpiresAt.getTime() < Date.now()) {
    await clearRefreshTokenSession(user);
    throw new HttpError(401, 'Refresh token expired');
  }

  const auth = await buildAuthResponse(user);

  res.status(200).json({
    message: 'Token refreshed successfully',
    ...auth,
  });
}

async function logout(req, res) {
  const refreshToken = req.body?.refreshToken;
  const refreshTokenHash = hashRefreshToken(refreshToken);

  try {
    const user = await getUserByRefreshTokenHash(refreshTokenHash);
    await clearRefreshTokenSession(user);
  } catch (error) {
    if (!(error instanceof HttpError) || error.statusCode !== 401) {
      throw error;
    }
  }

  res.status(200).json({ message: 'Logout successful' });
}

async function getCurrentUser(req, res) {
  const user = await getUserByIdOrThrow(req.auth.userId);
  res.status(200).json({ user: buildAuthUser(user) });
}

module.exports = {
  getCurrentUser,
  login,
  logout,
  refresh,
  register,
};
