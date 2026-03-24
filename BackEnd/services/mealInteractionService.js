const Meal = require('../models/Meal');
const User = require('../models/User');
const HttpError = require('../utils/httpError');
const { serializeMealForClient } = require('../utils/ingredientEntries');

async function getMealByIdOrThrow(mealId) {
  const meal = await Meal.findById(mealId).lean();

  if (!meal) {
    throw new HttpError(404, 'Meal not found');
  }

  return meal;
}

async function getFavoriteMealsForUser(userId) {
  const user = await User.findById(userId).populate('favoriteMealIds');

  if (!user) {
    throw new HttpError(404, 'User not found');
  }

  return (user.favoriteMealIds || []).map(meal =>
    serializeMealForClient(typeof meal.toObject === 'function' ? meal.toObject() : meal)
  );
}

async function getMealInteractionsForUser(userId) {
  const user = await User.findById(userId).lean();

  if (!user) {
    throw new HttpError(404, 'User not found');
  }

  return {
    favoriteMealIds: (user.favoriteMealIds || []).map(id => id.toString()),
    feedbackByMealId: (user.mealFeedback || []).reduce((acc, item) => {
      acc[item.mealId.toString()] = {
        sentiment: item.sentiment,
        note: item.note || '',
        updatedAt: item.updatedAt,
      };
      return acc;
    }, {}),
  };
}

async function toggleFavoriteMealForUser(userId, mealId, isFavorite) {
  await getMealByIdOrThrow(mealId);
  const user = await User.findById(userId);

  if (!user) {
    throw new HttpError(404, 'User not found');
  }

  const favoriteIds = new Set((user.favoriteMealIds || []).map(id => id.toString()));
  const currentlyFavorite = favoriteIds.has(mealId.toString());
  const nextFavoriteState = typeof isFavorite === 'boolean' ? isFavorite : !currentlyFavorite;

  if (nextFavoriteState) {
    favoriteIds.add(mealId.toString());
  } else {
    favoriteIds.delete(mealId.toString());
  }

  user.favoriteMealIds = [...favoriteIds];
  await user.save();

  return {
    mealId: mealId.toString(),
    isFavorite: nextFavoriteState,
    favoritesCount: user.favoriteMealIds.length,
  };
}

async function setMealFeedbackForUser(userId, mealId, payload = {}) {
  await getMealByIdOrThrow(mealId);
  const user = await User.findById(userId);

  if (!user) {
    throw new HttpError(404, 'User not found');
  }

  const sentiment = typeof payload.sentiment === 'string'
    ? payload.sentiment.trim().toLowerCase()
    : '';
  const note = typeof payload.note === 'string' ? payload.note.trim() : '';

  const existingIndex = (user.mealFeedback || []).findIndex(
    item => item.mealId.toString() === mealId.toString()
  );

  if (!sentiment) {
    if (existingIndex >= 0) {
      user.mealFeedback.splice(existingIndex, 1);
      await user.save();
    }

    return {
      mealId: mealId.toString(),
      sentiment: null,
      note: '',
    };
  }

  if (!['like', 'dislike'].includes(sentiment)) {
    throw new HttpError(400, 'sentiment must be one of: like, dislike');
  }

  const nextItem = {
    mealId,
    sentiment,
    note,
    updatedAt: new Date(),
  };

  if (existingIndex >= 0) {
    user.mealFeedback[existingIndex] = nextItem;
  } else {
    user.mealFeedback.push(nextItem);
  }

  await user.save();

  return {
    mealId: mealId.toString(),
    sentiment,
    note,
  };
}

module.exports = {
  getFavoriteMealsForUser,
  getMealInteractionsForUser,
  setMealFeedbackForUser,
  toggleFavoriteMealForUser,
};
