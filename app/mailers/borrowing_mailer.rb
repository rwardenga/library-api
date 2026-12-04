# Return reminders for borrowed books. Sent by Borrowings::SendReminders.
class BorrowingMailer < ApplicationMailer
  before_action { @borrowing = params.fetch(:borrowing) }

  def due_soon
    remind subject: "Reminder: \"#{@borrowing.book.title}\" is due on #{I18n.l(@borrowing.due_on, format: :long)}"
  end

  def due_today
    remind subject: "Reminder: \"#{@borrowing.book.title}\" is due today"
  end

  private

  # Delivered asynchronously: if the book came back in the meantime, `mail` is
  # not called and ActionMailer sends nothing.
  def remind(subject:)
    return unless @borrowing.active?

    mail to: email_address_with_name(@borrowing.reader.email, @borrowing.reader.name), subject:
  end
end
