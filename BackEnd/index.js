require('dotenv').config();

const app = require('./app');
const connectDB = require('./db');
const Meal = require('./models/Meal');
const seedIngredients = require('./seedIngredients');
const PORT = Number(process.env.PORT) || 3000;

// Kết nối MongoDB
//seedIngredients(); 
// Danh sách món ăn đầy đủ (203 món) với group
const initialMeals = require('./data/initialMeals');

const seedDatabase = async () => {
    try {
        const shouldReplaceMeals = process.env.REPLACE_MEALS_ON_SEED === 'true';
        const existingMeals = await Meal.countDocuments();

        if (!shouldReplaceMeals && existingMeals > 0) {
            console.log(`Meal seeding skipped: found ${existingMeals} existing meals.`);
            return;
        }

        if (shouldReplaceMeals) {
            await Meal.deleteMany({});
        }

        await Meal.insertMany(initialMeals);
        console.log('Database seeded with', initialMeals.length, 'meals');
    } catch (error) {
        console.error('Error seeding database:', error);
    }
};

async function startServer() {
    await connectDB();

    if (process.env.AUTO_SEED_MEALS === 'true') {
        await seedDatabase();
    }

    app.listen(PORT, () => {
        console.log(`Server running on port ${PORT}`);
    });
}

startServer().catch(error => {
    console.error('Server startup error:', error);
    process.exit(1);
});
