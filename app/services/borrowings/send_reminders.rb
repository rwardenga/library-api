# Sends return reminders for active borrowings. Run daily by Borrowings::SendRemindersJob.
#
# - due_soon:  due within the next 3 days (not today). Catches up if a daily run
#              was missed: a borrowing due in 2 days still gets its reminder.
# - due_today: due today.
#
# Each reminder goes out at most once per borrowing. It is claimed with an atomic
# UPDATE ... WHERE <kind>_reminder_sent_at IS NULL before delivery, so overlapping
# runs never send duplicates. The trade-off: if enqueueing the email fails right
# after the claim, that reminder is skipped rather than risking a duplicate.
class Borrowings::SendReminders
  DUE_SOON_DAYS = 3

  def self.call
    today = Date.current
    {
      due_soon: send_reminders(:due_soon, due_on: (today + 1)..(today + DUE_SOON_DAYS)),
      due_today: send_reminders(:due_today, due_on: today)
    }
  end

  def self.send_reminders(kind, due_on:)
    sent_at_column = :"#{kind}_reminder_sent_at"
    pending = Borrowing.active.where(due_on:, sent_at_column => nil)

    pending.find_each.count do |borrowing|
      claimed = pending.where(id: borrowing.id).update_all(sent_at_column => Time.current) == 1
      BorrowingMailer.with(borrowing:).public_send(kind).deliver_later if claimed
      claimed
    end
  end
  private_class_method :send_reminders
end
