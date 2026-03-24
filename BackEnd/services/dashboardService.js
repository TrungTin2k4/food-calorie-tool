const MealHistory = require('../models/MealHistory');
const User = require('../models/User');
const HttpError = require('../utils/httpError');
const { getWeeklyIngredientsForUser } = require('./ingredientService');
const { serializeMealForClient } = require('../utils/ingredientEntries');

function getBmiCategory(bmi) {
  if (bmi == null) return 'unknown';
  if (bmi < 18.5) return 'underweight';
  if (bmi < 25) return 'normal';
  if (bmi < 30) return 'overweight';
  return 'obese';
}

function getLongestStreak(dayKeys) {
  const order = ['monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday', 'sunday'];
  const selected = order.map(day => dayKeys.includes(day) ? 1 : 0);
  let current = 0;
  let longest = 0;

  for (const flag of selected) {
    current = flag ? current + 1 : 0;
    if (current > longest) {
      longest = current;
    }
  }

  return longest;
}

async function getDashboardForUser(userId) {
  const user = await User.findById(userId).populate('favoriteMealIds');

  if (!user) {
    throw new HttpError(404, 'User not found');
  }

  const mealHistories = await MealHistory.find({ userId }).lean();
  const weeklyIngredients = await getWeeklyIngredientsForUser(userId);
  const dayKeys = mealHistories.map(history => history.day);

  const totals = mealHistories.reduce(
    (acc, history) => {
      const meals = history.meals || [];
      acc.totalMeals += meals.length;
      acc.totalCalories += meals.reduce((sum, meal) => sum + (meal.calories || 0), 0);
      return acc;
    },
    { totalMeals: 0, totalCalories: 0 }
  );

  const bmi =
    user.weight != null && user.height != null && user.height > 0
      ? user.weight / Math.pow(user.height / 100, 2)
      : null;

  const mealFeedback = user.mealFeedback || [];
  const likedMealsCount = mealFeedback.filter(item => item.sentiment === 'like').length;
  const dislikedMealsCount = mealFeedback.filter(item => item.sentiment === 'dislike').length;
  const favoriteMeals = (user.favoriteMealIds || []).map(meal =>
    serializeMealForClient(typeof meal.toObject === 'function' ? meal.toObject() : meal)
  );

  return {
    summary: {
      bmi: bmi == null ? null : Number(bmi.toFixed(2)),
      bmiCategory: getBmiCategory(bmi),
      weight: user.weight ?? null,
      height: user.height ?? null,
      goal: user.goal || '',
      plannedDaysCount: mealHistories.length,
      totalMealsLogged: totals.totalMeals,
      totalCaloriesThisWeek: totals.totalCalories,
      averageCaloriesPerPlannedDay:
        mealHistories.length > 0 ? Math.round(totals.totalCalories / mealHistories.length) : 0,
      groceryTotalPrice: weeklyIngredients.totalPrice,
      groceryItemsCount: weeklyIngredients.totalItems,
      favoriteMealsCount: favoriteMeals.length,
      likedMealsCount,
      dislikedMealsCount,
      mealPlanStreak: getLongestStreak(dayKeys),
    },
    favoriteMeals: favoriteMeals.slice(0, 5),
    favoriteMealIds: favoriteMeals.map(meal => meal._id?.toString()).filter(Boolean),
    feedbackByMealId: mealFeedback.reduce((acc, item) => {
      acc[item.mealId.toString()] = {
        sentiment: item.sentiment,
        note: item.note || '',
        updatedAt: item.updatedAt,
      };
      return acc;
    }, {}),
  };
}

module.exports = {
  getDashboardForUser,
};
