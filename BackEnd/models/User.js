const mongoose = require('mongoose');

const MealFeedbackSchema = new mongoose.Schema(
    {
        mealId: { type: mongoose.Schema.Types.ObjectId, ref: 'Meal', required: true },
        sentiment: { type: String, enum: ['like', 'dislike'], required: true },
        note: { type: String, trim: true, default: '' },
        updatedAt: { type: Date, default: Date.now },
    },
    { _id: false }
);

const ReminderSettingsSchema = new mongoose.Schema(
    {
        breakfastEnabled: { type: Boolean, default: true },
        breakfastTime: { type: String, default: '07:00' },
        lunchEnabled: { type: Boolean, default: true },
        lunchTime: { type: String, default: '12:00' },
        dinnerEnabled: { type: Boolean, default: true },
        dinnerTime: { type: String, default: '19:00' },
        workoutEnabled: { type: Boolean, default: false },
        workoutTime: { type: String, default: '18:00' },
        waterEnabled: { type: Boolean, default: false },
        waterIntervalMinutes: { type: Number, default: 120 },
        waterStartHour: { type: Number, default: 9 },
        waterEndHour: { type: Number, default: 21 },
    },
    { _id: false }
);

const userSchema = new mongoose.Schema(
    {
        name: { type: String, trim: true, default: '' },
        email: { type: String, required: true, unique: true, lowercase: true, trim: true },
        password: { type: String, required: true },
        role: { type: String, enum: ['user', 'admin'], default: 'user' },
        refreshTokenHash: { type: String, default: null },
        refreshTokenExpiresAt: { type: Date, default: null },
        age: { type: Number, default: null },
        gender: { type: String, enum: ['male', 'female', 'other', ''], default: '' },
        weight: { type: Number, default: null },
        height: { type: Number, default: null },
        goal: { type: String, default: '' },
        activityLevel: { type: String, default: '' },
        freeTime: { type: String, default: '' },
        familySize: { type: Number, default: null },
        weeklyBudget: { type: Number, default: null },
        reminders: { type: ReminderSettingsSchema, default: () => ({}) },
        favoriteMealIds: [{ type: mongoose.Schema.Types.ObjectId, ref: 'Meal' }],
        mealFeedback: { type: [MealFeedbackSchema], default: [] },
        disease: { type: String, trim: true, default: '' },
        surveyCompleted: { type: Boolean, default: false },
        startDate: { type: Date, default: null },
        dislikedMeals: { type: [String], default: [] },
        dislikedGroups: { type: [String], default: [] },
        dislikedIngredients: { type: [String], default: [] },
        dislikedBreakfastGroups: { type: [String], default: [] },
        dislikedLunchGroups: { type: [String], default: [] },
        dislikedDinnerGroups: { type: [String], default: [] },
    },
    {
        timestamps: true,
    }
);

module.exports = mongoose.model('User', userSchema);
