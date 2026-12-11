
const db = require('../../config/db');

// Get today's date based on Asia/Kolkata timezone.
function getTodayIST() {
  const parts = new Intl.DateTimeFormat('en-CA', {
    timeZone: 'Asia/Kolkata',
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
  }).formatToParts(new Date());

  const values = {};

  parts.forEach((part) => {
    if (part.type !== 'literal') {
      values[part.type] = Number(part.value);
    }
  });

  return {
    year: values.year,
    month: values.month,
    day: values.day,
  };
}

// Calculate the next birthday.
function getNextBirthday(dob, today) {
  const [birthYear, month, day] = dob.split('-').map(Number);

  let nextYear = today.year;

  function getBirthdayDate(year) {
    // Treat February 29 as February 28 in non-leap years.
    if (month === 2 && day === 29) {
      const isLeapYear =
        year % 4 === 0 &&
        (year % 100 !== 0 || year % 400 === 0);

      return Date.UTC(year, 1, isLeapYear ? 29 : 28);
    }

    return Date.UTC(year, month - 1, day);
  }

  const todayDate = Date.UTC(
    today.year,
    today.month - 1,
    today.day
  );

  let nextBirthday = getBirthdayDate(nextYear);

  if (nextBirthday < todayDate) {
    nextYear++;
    nextBirthday = getBirthdayDate(nextYear);
  }

  const daysLeft = Math.round(
    (nextBirthday - todayDate) / (1000 * 60 * 60 * 24)
  );

  return {
    daysLeft,
    turningAge: nextYear - birthYear,
  };
}

// Fetch actual customer records from the database.
async function getAllBirthdays() {
  const { rows } = await db.query(`
    SELECT id, name, phone, dob
    FROM customers
    WHERE dob IS NOT NULL
    ORDER BY name ASC
  `);

  const today = getTodayIST();

  return rows.map((customer) => {
    const { daysLeft, turningAge } = getNextBirthday(
      customer.dob,
      today
    );

    return {
      customerId: customer.id,
      name: customer.name,
      phone: customer.phone,
      dob: customer.dob,
      daysLeft,
      turningAge,
      isToday: daysLeft === 0,
    };
  });
}

/**
 * Get upcoming birthdays.
 * 2days = birthdays exactly 2 days away.
 * weekly = next 7 days.
 * monthly = next 30 days.
 */
exports.getUpcoming = async (range = 'monthly') => {
  const allowedRanges = {
    '2days': 2,
    weekly: 7,
    monthly: 30,
  };

  if (!Object.prototype.hasOwnProperty.call(allowedRanges, range)) {
    throw new Error('Invalid birthday range');
  }

  const birthdays = await getAllBirthdays();
  const maxDays = allowedRanges[range];

  return birthdays
    .filter((customer) => {
      if (range === '2days') {
        return customer.daysLeft === 2;
      }

      return customer.daysLeft >= 0 &&
        customer.daysLeft <= maxDays;
    })
    .sort((a, b) => a.daysLeft - b.daysLeft);
};

/**
 * Get customers whose birthday is exactly N days away.
 */
exports.getBirthdaysInDays = async (daysBefore = 2) => {
  const birthdays = await getAllBirthdays();

  return birthdays.filter(
    (customer) => customer.daysLeft === Number(daysBefore)
  );
};

/**
 * Placeholder for SMS/WhatsApp provider.
 * Actual sending will be configured after client approval.
 */
exports.sendCustomerMessage = async (phone, message) => {
  return {
    sent: false,
    message: 'SMS/WhatsApp provider is not configured yet.',
  };
};
