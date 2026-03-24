const express = require('express');

const { authenticateToken, ensureSameUserParam } = require('../middleware/auth');
const validate = require('../middleware/validate');
const mealHistoryController = require('../controllers/mealHistoryController');

const router = express.Router();

function validateSaveMealHistory(req) {
  const errors = [];
  const { day, meals } = req.body || {};

  if (!day || typeof day !== 'string') {
    errors.push('day is required');
  }

  if (!Array.isArray(meals) || meals.length === 0) {
    errors.push('meals must be a non-empty array');
  }

  return errors;
}

router.use(authenticateToken);

router.post('/', validate(validateSaveMealHistory), mealHistoryController.saveMyMealHistory);
router.get('/me/:day', mealHistoryController.getMyMealHistoryByDay);
router.get('/me', mealHistoryController.getMyMealHistories);
router.delete('/me/:day', mealHistoryController.deleteMyMealHistoryByDay);
router.get('/:userId/:day', ensureSameUserParam('userId'), mealHistoryController.getUserMealHistoryByDay);
router.get('/:userId', ensureSameUserParam('userId'), mealHistoryController.getUserMealHistories);

module.exports = router;
