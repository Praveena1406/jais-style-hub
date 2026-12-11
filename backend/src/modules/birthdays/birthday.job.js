
const cron = require('node-cron');
const birthdayService = require('./birthday.service');
const notificationService = require('../notifications/notification.service');
const settingsRepo = require('../../db/settingsRepo');
const db = require('../../config/db');

exports.startBirthdayJob = () => {
  cron.schedule(
    '* * * * *',
    async () => {
      try {
        const settings = await settingsRepo.getSettings();

        const reminderDays = Number(
          settings?.dobReminderDaysBefore ?? 2
        );

        const birthdays =
          await birthdayService.getBirthdaysInDays(reminderDays);

        // Today's date in India
        const today = new Intl.DateTimeFormat('en-CA', {
          timeZone: 'Asia/Kolkata',
          year: 'numeric',
          month: '2-digit',
          day: '2-digit',
        }).format(new Date());

        const currentYear = Number(today.slice(0, 4));

        for (const customer of birthdays) {
          // Prevent duplicate birthday notifications on the same date
          const existingNotification = await db.query(
            `SELECT id
             FROM notifications
             WHERE type = 'birthday'
               AND data->>'customerId' = $1
               AND data->>'reminderDate' = $2
             LIMIT 1`,
            [String(customer.customerId), today]
          );

          if (existingNotification.rows.length === 0) {
            await notificationService.notifyAdmin({
              type: 'birthday',
              title: 'Upcoming Birthday!',
              body: `${customer.name}'s birthday is in ${customer.daysLeft} days.`,
              data: {
                customerId: customer.customerId,
                daysLeft: customer.daysLeft,
                reminderDate: today,
              },
            });
          }

          // Send customer wish only when enabled
          if (settings?.autoSendCustomerWishes) {
            const { rows } = await db.query(
              `SELECT last_wish_year
               FROM customers
               WHERE id = $1`,
              [customer.customerId]
            );

            if (
              rows.length > 0 &&
              Number(rows[0].lastWishYear) !== currentYear
            ) {
              const template =
                settings.wishMessageTemplate ||
                "Happy Birthday {name}! Wishing you a wonderful year ahead. - Jai's Style Hub";

              const message = template.replaceAll(
                '{name}',
                customer.name
              );

              const result =
                await birthdayService.sendCustomerMessage(
                  customer.phone,
                  message
                );

              if (result.sent) {
                await db.query(
                  `UPDATE customers
                   SET last_wish_year = $1
                   WHERE id = $2`,
                  [currentYear, customer.customerId]
                );
              }
            }
          }
        }
      } catch (error) {
        console.error('[birthday job] error:', error);
      }
    },
    {
      timezone: 'Asia/Kolkata',
    }
  );
};
