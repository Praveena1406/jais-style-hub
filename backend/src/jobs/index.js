// CORE - each module registers its own scheduled job here (one line each).
const { startBirthdayJob } = require('../modules/birthdays/birthday.job'); // Member 3

exports.startAllJobs = () => {
  startBirthdayJob();
};
