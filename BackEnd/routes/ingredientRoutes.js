const express = require('express');

const { authenticateToken, ensureRole, ensureSameUserParam } = require('../middleware/auth');
const validate = require('../middleware/validate');
const ingredientController = require('../controllers/ingredientController');

const router = express.Router();

function validateIngredientUpsert(req) {
  const errors = [];
  const { name, price } = req.body || {};

  if (!name || typeof name !== 'string') {
    errors.push('Ingredient name is required');
  }

  if (price !== undefined && price !== null && Number.isNaN(Number(price))) {
    errors.push('price must be a number');
  }

  return errors;
}

router.get('/me/week', authenticateToken, ingredientController.getMyWeeklyIngredients);
router.get('/me/:day', authenticateToken, ingredientController.getMyIngredientsByDay);
router.get(
  '/:userId/:day',
  authenticateToken,
  ensureSameUserParam('userId'),
  ingredientController.getUserIngredientsByDay
);
router.get('/:ingredientId', ingredientController.getIngredient);
router.post('/', authenticateToken, ensureRole('admin'), validate(validateIngredientUpsert), ingredientController.createOrUpdateIngredient);
router.put('/:ingredientId', authenticateToken, ensureRole('admin'), validate(validateIngredientUpsert), ingredientController.updateIngredientRecord);
router.delete('/:ingredientId', authenticateToken, ensureRole('admin'), ingredientController.deleteIngredientRecord);
router.get('/', ingredientController.getIngredients);

module.exports = router;
