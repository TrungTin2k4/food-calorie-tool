const {
  buildPreferencesPayload,
  buildProfilePayload,
  updateUserProfileFields,
} = require('../services/profileService');
const { getDashboardForUser } = require('../services/dashboardService');
const { buildAuthUser, getUserByIdOrThrow } = require('../services/userService');

async function getMyProfile(req, res) {
  const user = await getUserByIdOrThrow(req.auth.userId);

  res.status(200).json({
    user: buildAuthUser(user),
    profile: buildProfilePayload(user),
  });
}

async function updateMyProfile(req, res) {
  const user = await getUserByIdOrThrow(req.auth.userId);
  updateUserProfileFields(user, req.body || {});
  await user.save();

  res.status(200).json({
    message: 'Profile updated successfully',
    user: buildAuthUser(user),
    profile: buildProfilePayload(user),
  });
}

async function getMyPreferences(req, res) {
  const user = await getUserByIdOrThrow(req.auth.userId);

  res.status(200).json({
    user: buildAuthUser(user),
    preferences: buildPreferencesPayload(user),
  });
}

async function updateMyPreferences(req, res) {
  const user = await getUserByIdOrThrow(req.auth.userId);
  updateUserProfileFields(user, req.body || {});
  await user.save();

  res.status(200).json({
    message: 'Preferences updated successfully',
    user: buildAuthUser(user),
    preferences: buildPreferencesPayload(user),
  });
}

async function getMyDashboard(req, res) {
  const user = await getUserByIdOrThrow(req.auth.userId);
  const dashboard = await getDashboardForUser(req.auth.userId);

  res.status(200).json({
    user: buildAuthUser(user),
    dashboard,
  });
}

module.exports = {
  getMyDashboard,
  getMyPreferences,
  getMyProfile,
  updateMyPreferences,
  updateMyProfile,
};
