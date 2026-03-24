const jwt = require('jsonwebtoken');
const crypto = require('crypto');

const DEFAULT_JWT_SECRET = 'development-secret-change-me';
const DEFAULT_JWT_EXPIRES_IN = '15m';
const DEFAULT_REFRESH_TOKEN_TTL_DAYS = 30;

function getJwtSecret() {
  return process.env.JWT_SECRET || DEFAULT_JWT_SECRET;
}

function signAuthToken(user) {
  return jwt.sign(
    {
      sub: user._id.toString(),
      email: user.email,
      role: user.role || 'user',
    },
    getJwtSecret(),
    {
      expiresIn: process.env.JWT_EXPIRES_IN || DEFAULT_JWT_EXPIRES_IN,
    }
  );
}

function getRefreshTokenTtlMs() {
  const days = Number(process.env.REFRESH_TOKEN_TTL_DAYS || DEFAULT_REFRESH_TOKEN_TTL_DAYS);
  return (Number.isNaN(days) || days <= 0 ? DEFAULT_REFRESH_TOKEN_TTL_DAYS : days) * 24 * 60 * 60 * 1000;
}

function generateRefreshToken() {
  return crypto.randomBytes(48).toString('hex');
}

function hashRefreshToken(refreshToken) {
  return crypto.createHash('sha256').update(String(refreshToken || '')).digest('hex');
}

function buildRefreshTokenSession() {
  const refreshToken = generateRefreshToken();

  return {
    refreshToken,
    refreshTokenHash: hashRefreshToken(refreshToken),
    refreshTokenExpiresAt: new Date(Date.now() + getRefreshTokenTtlMs()),
  };
}

function authenticateToken(req, res, next) {
  const authHeader = req.headers.authorization || '';

  if (!authHeader.startsWith('Bearer ')) {
    return res.status(401).json({ error: 'Authentication token is required' });
  }

  const token = authHeader.slice(7);

  try {
    const decoded = jwt.verify(token, getJwtSecret());
    req.auth = {
      userId: decoded.sub,
      email: decoded.email,
      role: decoded.role || 'user',
      token,
    };
    next();
  } catch (error) {
    return res.status(401).json({ error: 'Invalid or expired authentication token' });
  }
}

function ensureSameUserParam(paramName = 'userId') {
  return (req, res, next) => {
    if (req.params[paramName] !== req.auth.userId) {
      return res.status(403).json({ error: 'You are not allowed to access this resource' });
    }

    next();
  };
}

function ensureRole(roles) {
  const allowedRoles = Array.isArray(roles) ? roles : [roles];

  return (req, res, next) => {
    if (!allowedRoles.includes(req.auth.role)) {
      return res.status(403).json({ error: 'You are not allowed to access this resource' });
    }

    next();
  };
}

module.exports = {
  authenticateToken,
  buildRefreshTokenSession,
  ensureSameUserParam,
  ensureRole,
  hashRefreshToken,
  signAuthToken,
};
