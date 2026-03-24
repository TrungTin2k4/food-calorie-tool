require('dotenv').config();

const fs = require('fs');
const path = require('path');
const connectDB = require('../db');
const { disconnectDB } = require('../db');
const Ingredient = require('../models/Ingredient');
const Meal = require('../models/Meal');
const MealHistory = require('../models/MealHistory');
const {
  buildIngredientLookupList,
  findIngredientMatchForEntry,
  normalizeIngredientEntries,
} = require('../utils/ingredientEntries');

function attachIngredientIds(entries, ingredientList) {
  return normalizeIngredientEntries(entries).map(entry => {
    const matchedIngredient = findIngredientMatchForEntry(entry, ingredientList);

    return {
      ...entry,
      ingredientId: matchedIngredient?._id || entry.ingredientId || null,
    };
  });
}

function buildUnmatchedSummary(items, kind, ingredientList) {
  const unmatched = [];

  items.forEach(item => {
    const sourceId = item._id?.toString();
    const sourceName = item.name || item.day || sourceId;
    const mealGroups = item.meals || [item];

    mealGroups.forEach(meal => {
      normalizeIngredientEntries(meal.ingredients).forEach(entry => {
        const matchedIngredient = findIngredientMatchForEntry(entry, ingredientList);

        if (!matchedIngredient) {
          unmatched.push({
            kind,
            sourceId,
            sourceName,
            mealName: meal.mealName || meal.name || null,
            displayText: entry.displayText,
            normalizedName: entry.name,
            quantity: entry.quantity,
            unit: entry.unit,
          });
        }
      });
    });
  });

  return unmatched;
}

function writeMigrationReport(report) {
  const reportsDir = path.join(__dirname, '..', 'reports');
  fs.mkdirSync(reportsDir, { recursive: true });
  const reportPath = path.join(reportsDir, 'ingredient-migration-report.json');
  fs.writeFileSync(reportPath, `${JSON.stringify(report, null, 2)}\n`, 'utf8');
  return reportPath;
}

async function migrateMeals(ingredientList) {
  const meals = await Meal.find();
  let updatedMeals = 0;

  for (const meal of meals) {
    const normalizedIngredients = attachIngredientIds(meal.ingredients, ingredientList);
    const hasChanged = JSON.stringify(meal.ingredients) !== JSON.stringify(normalizedIngredients);

    if (hasChanged) {
      meal.ingredients = normalizedIngredients;
      meal.ingredientSchemaVersion = 2;
      await meal.save();
      updatedMeals += 1;
    }
  }

  return updatedMeals;
}

async function migrateMealHistories(ingredientList) {
  const histories = await MealHistory.find();
  let updatedHistories = 0;

  for (const history of histories) {
    let historyChanged = false;

    history.meals = history.meals.map(meal => {
      const normalizedIngredients = attachIngredientIds(meal.ingredients, ingredientList);
      const hasChanged = JSON.stringify(meal.ingredients) !== JSON.stringify(normalizedIngredients);

      if (hasChanged || meal.ingredientSchemaVersion !== 2) {
        historyChanged = true;
      }

      return {
        ...meal.toObject(),
        ingredients: normalizedIngredients,
        ingredientSchemaVersion: 2,
      };
    });

    if (historyChanged) {
      await history.save();
      updatedHistories += 1;
    }
  }

  return updatedHistories;
}

async function run() {
  const isReportOnly = process.argv.includes('--report-only') || process.argv.includes('--dry-run');
  await connectDB();

  const ingredientList = buildIngredientLookupList(await Ingredient.find().lean());
  const meals = await Meal.find().lean();
  const mealHistories = await MealHistory.find().lean();

  const unmatchedMeals = buildUnmatchedSummary(meals, 'meal', ingredientList);
  const unmatchedMealHistories = buildUnmatchedSummary(mealHistories, 'mealHistory', ingredientList);

  const report = {
    generatedAt: new Date().toISOString(),
    ingredientCount: ingredientList.length,
    mealCount: meals.length,
    mealHistoryCount: mealHistories.length,
    unmatchedMeals: unmatchedMeals.length,
    unmatchedMealHistories: unmatchedMealHistories.length,
    samples: {
      unmatchedMeals: unmatchedMeals.slice(0, 50),
      unmatchedMealHistories: unmatchedMealHistories.slice(0, 50),
    },
  };

  const reportPath = writeMigrationReport(report);

  if (isReportOnly) {
    console.log(
      `Ingredient migration report generated at ${reportPath}. Unmatched meals: ${report.unmatchedMeals}, unmatched meal histories: ${report.unmatchedMealHistories}.`
    );
    return;
  }

  const updatedMeals = await migrateMeals(ingredientList);
  const updatedHistories = await migrateMealHistories(ingredientList);

  console.log(
    `Structured ingredient migration completed. Updated meals: ${updatedMeals}, updated meal histories: ${updatedHistories}. Report: ${reportPath}`
  );
}

run()
  .catch(error => {
    console.error('Structured ingredient migration failed:', error);
    process.exitCode = 1;
  })
  .finally(async () => {
    await disconnectDB();
  });
