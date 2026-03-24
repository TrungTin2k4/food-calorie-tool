function sanitizeStringArray(values) {
  if (!Array.isArray(values)) {
    return undefined;
  }

  return [...new Set(
    values
      .filter(value => typeof value === 'string')
      .map(value => value.trim().toLowerCase())
      .filter(Boolean)
  )];
}

function buildReminderSettingsPayload(reminders = {}) {
  return {
    breakfastEnabled: reminders.breakfastEnabled !== false,
    breakfastTime: reminders.breakfastTime || '07:00',
    lunchEnabled: reminders.lunchEnabled !== false,
    lunchTime: reminders.lunchTime || '12:00',
    dinnerEnabled: reminders.dinnerEnabled !== false,
    dinnerTime: reminders.dinnerTime || '19:00',
    workoutEnabled: reminders.workoutEnabled === true,
    workoutTime: reminders.workoutTime || '18:00',
    waterEnabled: reminders.waterEnabled === true,
    waterIntervalMinutes: reminders.waterIntervalMinutes ?? 120,
    waterStartHour: reminders.waterStartHour ?? 9,
    waterEndHour: reminders.waterEndHour ?? 21,
  };
}

function isValidTimeString(value) {
  return /^([01]\d|2[0-3]):([0-5]\d)$/.test(String(value || ''));
}

function buildProfilePayload(user) {
  return {
    name: user.name || '',
    disease: user.disease || '',
    age: user.age ?? null,
    gender: user.gender || '',
    weight: user.weight ?? null,
    height: user.height ?? null,
    goal: user.goal || '',
    activityLevel: user.activityLevel || '',
    freeTime: user.freeTime || '',
    familySize: user.familySize ?? null,
    weeklyBudget: user.weeklyBudget ?? null,
    reminders: buildReminderSettingsPayload(user.reminders || {}),
    surveyCompleted: Boolean(user.surveyCompleted),
    startDate: user.startDate || null,
    dislikes: {
      dislikedMeals: user.dislikedMeals || [],
      dislikedGroups: user.dislikedGroups || [],
      dislikedIngredients: user.dislikedIngredients || [],
      dislikedBreakfastGroups: user.dislikedBreakfastGroups || [],
      dislikedLunchGroups: user.dislikedLunchGroups || [],
      dislikedDinnerGroups: user.dislikedDinnerGroups || [],
    },
  };
}

function updateUserProfileFields(user, updates = {}) {
  const assignString = (field, value) => {
    if (typeof value === 'string') {
      user[field] = value.trim();
    }
  };

  const assignNullableNumber = (field, value) => {
    if (value === null || value === '') {
      user[field] = null;
      return;
    }

    if (value !== undefined) {
      const parsed = Number(value);
      if (!Number.isNaN(parsed)) {
        user[field] = parsed;
      }
    }
  };

  if ('name' in updates) assignString('name', updates.name);
  if ('disease' in updates) assignString('disease', updates.disease);
  if ('goal' in updates) assignString('goal', updates.goal);
  if ('activityLevel' in updates) assignString('activityLevel', updates.activityLevel);
  if ('freeTime' in updates) assignString('freeTime', updates.freeTime);

  if ('gender' in updates && typeof updates.gender === 'string') {
    const normalizedGender = updates.gender.trim().toLowerCase();
    if (['male', 'female', 'other', ''].includes(normalizedGender)) {
      user.gender = normalizedGender;
    }
  }

  assignNullableNumber('age', updates.age);
  assignNullableNumber('weight', updates.weight);
  assignNullableNumber('height', updates.height);
  assignNullableNumber('familySize', updates.familySize);
  assignNullableNumber('weeklyBudget', updates.weeklyBudget);

  if ('surveyCompleted' in updates) {
    user.surveyCompleted = Boolean(updates.surveyCompleted);
  }

  if ('startDate' in updates) {
    if (!updates.startDate) {
      user.startDate = null;
    } else {
      const parsedDate = new Date(updates.startDate);
      if (!Number.isNaN(parsedDate.getTime())) {
        user.startDate = parsedDate;
      }
    }
  }

  if (updates.dislikes && typeof updates.dislikes === 'object') {
    const dislikeKeys = [
      'dislikedMeals',
      'dislikedGroups',
      'dislikedIngredients',
      'dislikedBreakfastGroups',
      'dislikedLunchGroups',
      'dislikedDinnerGroups',
    ];

    dislikeKeys.forEach(key => {
      const sanitized = sanitizeStringArray(updates.dislikes[key]);
      if (sanitized !== undefined) {
        user[key] = sanitized;
      }
    });
  }

  if (updates.reminders && typeof updates.reminders === 'object' && !Array.isArray(updates.reminders)) {
    const current = buildReminderSettingsPayload(user.reminders || {});
    const reminderUpdates = updates.reminders;

    const assignBoolean = key => {
      if (key in reminderUpdates) {
        current[key] = Boolean(reminderUpdates[key]);
      }
    };

    const assignTime = key => {
      if (typeof reminderUpdates[key] === 'string' && isValidTimeString(reminderUpdates[key])) {
        current[key] = reminderUpdates[key];
      }
    };

    const assignBoundedNumber = (key, min, max) => {
      if (key in reminderUpdates) {
        const parsed = Number(reminderUpdates[key]);
        if (!Number.isNaN(parsed) && parsed >= min && parsed <= max) {
          current[key] = parsed;
        }
      }
    };

    assignBoolean('breakfastEnabled');
    assignBoolean('lunchEnabled');
    assignBoolean('dinnerEnabled');
    assignBoolean('workoutEnabled');
    assignBoolean('waterEnabled');
    assignTime('breakfastTime');
    assignTime('lunchTime');
    assignTime('dinnerTime');
    assignTime('workoutTime');
    assignBoundedNumber('waterIntervalMinutes', 30, 360);
    assignBoundedNumber('waterStartHour', 0, 23);
    assignBoundedNumber('waterEndHour', 0, 23);

    user.reminders = current;
  }
}

function buildPreferencesPayload(user) {
  const profile = buildProfilePayload(user);

  return {
    goal: profile.goal,
    activityLevel: profile.activityLevel,
    freeTime: profile.freeTime,
    familySize: profile.familySize,
    weeklyBudget: profile.weeklyBudget,
    reminders: profile.reminders,
    disease: profile.disease,
    dislikes: profile.dislikes,
  };
}

module.exports = {
  buildReminderSettingsPayload,
  buildPreferencesPayload,
  buildProfilePayload,
  isValidTimeString,
  updateUserProfileFields,
};
