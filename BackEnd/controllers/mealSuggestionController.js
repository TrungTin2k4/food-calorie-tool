const { suggestMeals } = require('../services/mealSuggestionService');

async function suggest(req, res) {
  const data = await suggestMeals(req.body || {});
  res.status(200).json(data);
}

module.exports = {
  suggest,
};
