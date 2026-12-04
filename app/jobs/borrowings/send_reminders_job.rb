# Scheduled daily in config/recurring.yml.
class Borrowings::SendRemindersJob < ApplicationJob
  queue_as :default

  def perform
    sent = Borrowings::SendReminders.call
    Rails.logger.info("[Borrowings::SendRemindersJob] Reminders sent: #{sent}")
  end
end
