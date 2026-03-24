require('dotenv').config();

const connectDB = require('../db');
const { disconnectDB } = require('../db');
const Ingredient = require('../models/Ingredient');
const seedIngredients = require('../seedIngredients');

async function run() {
  await connectDB();

  const items = seedIngredients.ingredientsData || [];
  let updatedCount = 0;

  for (const item of items) {
    await Ingredient.findOneAndUpdate(
      { name: item.name.toLowerCase() },
      {
        $set: {
          price: item.price || 0,
          unit: item.unit || 'kg',
          aliases: item.aliases || [],
          image_url: item.image_url || null,
          category: item.category || null,
        },
      },
      {
        upsert: true,
        new: true,
        setDefaultsOnInsert: true,
      }
    );
    updatedCount += 1;
  }

  console.log(`Seed ingredient sync completed. Upserted ${updatedCount} ingredients.`);
}

run()
  .catch(error => {
    console.error('Seed ingredient sync failed:', error);
    process.exitCode = 1;
  })
  .finally(async () => {
    await disconnectDB();
  });
