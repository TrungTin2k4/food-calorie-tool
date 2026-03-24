const HttpError = require('../utils/httpError');
const {
  deleteMealHistoryForUserDay,
  getMealHistoriesForUser,
  getMealHistoryForUserDay,
  saveMealHistoryForUser,
  serializeMealHistory,
} = require('../services/mealHistoryService');

async function saveMyMealHistory(req, res) {
  const { userId: bodyUserId, day, meals } = req.body || {};
  const userId = req.auth.userId;

  if (bodyUserId && bodyUserId !== userId) {
    throw new HttpError(403, 'userId does not match authenticated user');
  }

  const mealHistory = await saveMealHistoryForUser({ userId, day, meals });
  res.status(200).json({
    message: 'Meal history saved successfully',
    mealHistory: serializeMealHistory(mealHistory),
  });
}

async function getMyMealHistoryByDay(req, res) {
  const mealHistory = await getMealHistoryForUserDay(req.auth.userId, req.params.day);
  res.status(200).json(serializeMealHistory(mealHistory));
}

async function getMyMealHistories(req, res) {
  const mealHistories = await getMealHistoriesForUser(req.auth.userId);
  res.status(200).json(mealHistories.map(serializeMealHistory));
}

async function deleteMyMealHistoryByDay(req, res) {
  await deleteMealHistoryForUserDay(req.auth.userId, req.params.day);
  res.status(200).json({ message: 'Meal history deleted successfully' });
}

async function getUserMealHistoryByDay(req, res) {
  const mealHistory = await getMealHistoryForUserDay(req.params.userId, req.params.day);
  res.status(200).json(serializeMealHistory(mealHistory));
}

async function getUserMealHistories(req, res) {
  const mealHistories = await getMealHistoriesForUser(req.params.userId);
  res.status(200).json(mealHistories.map(serializeMealHistory));
}

module.exports = {
  deleteMyMealHistoryByDay,
  getMyMealHistories,
  getMyMealHistoryByDay,
  getUserMealHistories,
  getUserMealHistoryByDay,
  saveMyMealHistory,
};
