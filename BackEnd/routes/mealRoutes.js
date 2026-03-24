const express = require('express');

const { authenticateToken, ensureRole } = require('../middleware/auth');
const validate = require('../middleware/validate');
const mealController = require('../controllers/mealController');

const router = express.Router();

function validateMealUpsert(req) {
  const errors = [];
  const body = req.body || {};

  if (!body.name || typeof body.name !== 'string') {
    errors.push('Meal name is required');
  }

  if (body.ingredients !== undefined && !Array.isArray(body.ingredients) && !Array.isArray(body.ingredientItems)) {
    errors.push('ingredients must be an array');
  }

  ['calories', 'protein', 'fat', 'carbs'].forEach(field => {
    if (body[field] !== undefined && body[field] !== null && body[field] !== '' && Number.isNaN(Number(body[field]))) {
      errors.push(`${field} must be a number`);
    }
  });

  return errors;
}

function validateMealFeedback(req) {
  const errors = [];
  const { sentiment } = req.body || {};

  if (
    sentiment !== undefined &&
    sentiment !== null &&
    sentiment !== '' &&
    !['like', 'dislike'].includes(String(sentiment).toLowerCase())
  ) {
    errors.push('sentiment must be one of: like, dislike');
  }

  return errors;
}

router.get('/', mealController.getMeals);
router.get('/favorites/me', authenticateToken, mealController.getMyFavoriteMeals);
router.get('/interactions/me', authenticateToken, mealController.getMyMealInteractions);
router.get('/:mealId/ingredient-costs', mealController.getMealCosts);
router.get('/:mealId', mealController.getMeal);
router.post('/:mealId/favorite', authenticateToken, mealController.toggleFavoriteForCurrentUser);
router.put('/:mealId/feedback', authenticateToken, validate(validateMealFeedback), mealController.setFeedbackForCurrentUser);
router.post('/', authenticateToken, ensureRole('admin'), validate(validateMealUpsert), mealController.createMealRecord);
router.put('/:mealId', authenticateToken, ensureRole('admin'), validate(validateMealUpsert), mealController.updateMealRecord);
router.delete('/:mealId', authenticateToken, ensureRole('admin'), mealController.deleteMealRecord);

module.exports = router;
