require('dotenv').config();

const connectDB = require('../db');
const { disconnectDB } = require('../db');
const User = require('../models/User');

async function run() {
  const email = process.argv[2];

  if (!email) {
    throw new Error('Usage: node scripts/promoteAdmin.js <email>');
  }

  await connectDB();

  const normalizedEmail = email.trim().toLowerCase();
  const user = await User.findOne({ email: normalizedEmail });

  if (!user) {
    throw new Error(`User not found: ${normalizedEmail}`);
  }

  user.role = 'admin';
  await user.save();

  console.log(`Promoted ${normalizedEmail} to admin.`);
}

run()
  .catch(error => {
    console.error('Promote admin failed:', error.message || error);
    process.exitCode = 1;
  })
  .finally(async () => {
    await disconnectDB();
  });
