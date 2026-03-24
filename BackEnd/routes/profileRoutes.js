const express = require('express');

const { authenticateToken } = require('../middleware/auth');
const validate = require('../middleware/validate');
const profileController = require('../controllers/profileController');

const router = express.Router();

function validateProfileUpdate(req) {
  const errors = [];
  const body = req.body || {};

  const numericFields = ['age', 'weight', 'height', 'familySize', 'weeklyBudget'];
  numericFields.forEach(field => {
    if (body[field] !== undefined && body[field] !== null && body[field] !== '') {
      const parsed = Number(body[field]);
      if (Number.isNaN(parsed)) {
        errors.push(`${field} must be a number`);
      }
    }
  });

  if (body.gender !== undefined && typeof body.gender === 'string') {
    const gender = body.gender.trim().toLowerCase();
    if (!['male', 'female', 'other', ''].includes(gender)) {
      errors.push('gender must be one of: male, female, other');
    }
  }

  if (body.dislikes !== undefined && (typeof body.dislikes !== 'object' || Array.isArray(body.dislikes))) {
    errors.push('dislikes must be an object');
  }

  if (body.reminders !== undefined) {
    if (typeof body.reminders !== 'object' || Array.isArray(body.reminders)) {
      errors.push('reminders must be an object');
    } else {
      ['breakfastTime', 'lunchTime', 'dinnerTime', 'workoutTime'].forEach(field => {
        if (body.reminders[field] !== undefined && !/^([01]\d|2[0-3]):([0-5]\d)$/.test(String(body.reminders[field] || ''))) {
          errors.push(`${field} must use HH:mm format`);
        }
      });

      ['waterIntervalMinutes', 'waterStartHour', 'waterEndHour'].forEach(field => {
        if (body.reminders[field] !== undefined && Number.isNaN(Number(body.reminders[field]))) {
          errors.push(`${field} must be a number`);
        }
      });
    }
  }

  return errors;
}

router.get('/profile/me', authenticateToken, profileController.getMyProfile);
router.get('/preferences/me', authenticateToken, profileController.getMyPreferences);
router.get('/dashboard/me', authenticateToken, profileController.getMyDashboard);
router.put(
  '/profile/me',
  authenticateToken,
  validate(validateProfileUpdate),
  profileController.updateMyProfile
);
router.put(
  '/preferences/me',
  authenticateToken,
  validate(validateProfileUpdate),
  profileController.updateMyPreferences
);

module.exports = router;
