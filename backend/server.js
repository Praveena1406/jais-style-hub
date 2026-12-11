// CORE - do not edit without telling the team.
require('dotenv').config();
const app = require('./src/app');
const { connectDB } = require('./src/config/db');
const { startAllJobs } = require('./src/jobs');

const PORT = process.env.PORT || 5000;

(async () => {
  await connectDB();
  startAllJobs();
  app.listen(PORT, () => console.log(`API running on port ${PORT}`));
})();
