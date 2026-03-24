const express = require('express');

const validate = require('../middleware/validate');
const mealSuggestionController = require('../controllers/mealSuggestionController');

const router = express.Router();

function validateMealSuggestion(req) {
  const errors = [];
  const { weight, height, age, overrideTargetCalories } = req.body || {};

  if (weight === undefined || weight === null || Number.isNaN(Number(weight))) {
    errors.push('weight is required');
  } else if (Number(weight) <= 0) {
    errors.push('weight must be greater than 0');
  }

  if (height === undefined || height === null || Number.isNaN(Number(height))) {
    errors.push('height is required');
  } else if (Number(height) <= 0) {
    errors.push('height must be greater than 0');
  }

  if (age !== undefined && age !== null && age !== '' && Number.isNaN(Number(age))) {
    errors.push('age must be a number');
  }

  if (
    overrideTargetCalories !== undefined &&
    overrideTargetCalories !== null &&
    overrideTargetCalories !== '' &&
    Number.isNaN(Number(overrideTargetCalories))
  ) {
    errors.push('overrideTargetCalories must be a number');
  }

  return errors;
}

router.post('/suggest-meals', validate(validateMealSuggestion), mealSuggestionController.suggest);

module.exports = router;
