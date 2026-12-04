# Sends return reminders for active borrowings. Run daily by Borrowings::SendRemindersJob.
#
# - due_soon:  due within the next 3 days (not today). Catches up if a daily run
#              was missed: a borrowing due in 2 days still gets its reminder.
# - due_today: due today.
#
# Each reminder goes out at most once per borrowing. It is claimed with an atomic
# UPDATE ... WHERE <sent_at> IS NULL before delivery, so overlapping runs never
# send duplicates. The trade-off: if enqueueing the email fails right after the
# claim, that reminder is skipped rather than risking a duplicate.
class Borrowings::SendReminders
  DUE_SOON_DAYS = 3

  def self.call(today: Date.current) = new(today).call

  def initialize(today)
    @today = today
  end

  def call
    {
      due_soon: send_reminders(:due_soon, :due_soon_reminder_sent_at, (@today + 1)..(@today + DUE_SOON_DAYS)),
      due_today: send_reminders(:due_today, :due_today_reminder_sent_at, @today)
    }
  end

  private

  def send_reminders(kind, sent_at_column, due_on)
    candidates = Borrowing.active.where(due_on:, sent_at_column => nil)

    candidates.find_each.count do |borrowing|
      next false unless claim(borrowing, sent_at_column)

      BorrowingMailer.with(borrowing:).public_send(kind).deliver_later
      true
    end
  end

  def claim(borrowing, sent_at_column)
    Borrowing.active.where(id: borrowing.id, sent_at_column => nil).update_all(sent_at_column => Time.current) == 1
  end
end
