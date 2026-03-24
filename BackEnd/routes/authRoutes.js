const express = require('express');

const { authenticateToken } = require('../middleware/auth');
const validate = require('../middleware/validate');
const authController = require('../controllers/authController');

const router = express.Router();

function validateRegister(req) {
  const errors = [];
  const { email, password } = req.body || {};

  if (!email || typeof email !== 'string') {
    errors.push('Email is required');
  }

  if (!password || typeof password !== 'string') {
    errors.push('Password is required');
  } else if (password.length < 6) {
    errors.push('Password must be at least 6 characters');
  }

  return errors;
}

function validateLogin(req) {
  const errors = [];
  const { email, password } = req.body || {};

  if (!email || typeof email !== 'string') {
    errors.push('Email is required');
  }

  if (!password || typeof password !== 'string') {
    errors.push('Password is required');
  }

  return errors;
}

function validateRefreshTokenRequest(req) {
  const errors = [];
  const { refreshToken } = req.body || {};

  if (!refreshToken || typeof refreshToken !== 'string') {
    errors.push('refreshToken is required');
  }

  return errors;
}

router.post('/register', validate(validateRegister), authController.register);
router.post('/login', validate(validateLogin), authController.login);
router.post('/auth/refresh', validate(validateRefreshTokenRequest), authController.refresh);
router.post('/auth/logout', validate(validateRefreshTokenRequest), authController.logout);
router.get('/auth/me', authenticateToken, authController.getCurrentUser);

module.exports = router;
