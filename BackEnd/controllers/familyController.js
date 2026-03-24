const { generateFamilyMenu, getFamilyMinimumCost } = require('../services/familyMenuService');

async function getMinimumCost(req, res) {
  const data = await getFamilyMinimumCost();
  res.status(200).json(data);
}

async function createMenu(req, res) {
  const data = await generateFamilyMenu(req.body || {});
  res.status(200).json(data);
}

module.exports = {
  createMenu,
  getMinimumCost,
};
