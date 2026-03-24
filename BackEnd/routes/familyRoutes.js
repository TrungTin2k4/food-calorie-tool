const express = require('express');

const validate = require('../middleware/validate');
const familyController = require('../controllers/familyController');

const router = express.Router();

function validateFamilyMenuRequest(req) {
  const errors = [];
  const { familySize, weeklyBudget } = req.body || {};

  if (familySize === undefined || familySize === null || Number.isNaN(Number(familySize))) {
    errors.push('familySize is required');
  } else if (Number(familySize) <= 0) {
    errors.push('familySize must be greater than 0');
  }

  if (weeklyBudget === undefined || weeklyBudget === null || Number.isNaN(Number(weeklyBudget))) {
    errors.push('weeklyBudget is required');
  } else if (Number(weeklyBudget) <= 0) {
    errors.push('weeklyBudget must be greater than 0');
  }

  return errors;
}

router.get('/min-cost', familyController.getMinimumCost);
router.post('/menu', validate(validateFamilyMenuRequest), familyController.createMenu);
router.post('/generate-menu', validate(validateFamilyMenuRequest), familyController.createMenu);

module.exports = router;
