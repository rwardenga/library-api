RSpec.describe Borrowings::SendReminders do
  include ActiveJob::TestHelper

  let(:today) { Date.new(2026, 12, 4) }

  before { travel_to Time.zone.parse("2026-12-04 08:00") }

  def borrowing_due(due_on, **) = create(:borrowing, borrowed_at: (due_on - 30).in_time_zone, due_on:, **)

  def send_reminders = described_class.call(today:)

  def enqueued_reminders
    enqueued_jobs.select { |job| job["job_class"] == "ActionMailer::MailDeliveryJob" }
                 .map { |job| job["arguments"].values_at(1, 3).then { |kind, opts| [ kind, opts.dig("params", "borrowing", "_aj_globalid") ] } }
  end

  def reminder(kind, borrowing) = [ kind.to_s, borrowing.to_global_id.to_s ]

  it "sends due_soon for borrowings due in 1 to 3 days, and due_today for those due today" do
    in_three_days = borrowing_due(today + 3)
    in_one_day = borrowing_due(today + 1)
    due_today = borrowing_due(today)

    expect(send_reminders).to eq(due_soon: 2, due_today: 1)
    expect(enqueued_reminders).to contain_exactly(
      reminder(:due_soon, in_three_days), reminder(:due_soon, in_one_day), reminder(:due_today, due_today)
    )
  end

  it "records when each reminder was sent" do
    soon = borrowing_due(today + 3)
    due = borrowing_due(today)

    send_reminders

    expect(soon.reload.due_soon_reminder_sent_at).to eq(Time.current)
    expect(due.reload).to have_attributes(due_today_reminder_sent_at: Time.current, due_soon_reminder_sent_at: nil)
  end

  it "sends each reminder only once" do
    borrowing_due(today + 3)
    borrowing_due(today)

    send_reminders
    expect(send_reminders).to eq(due_soon: 0, due_today: 0)
    expect(enqueued_reminders.size).to eq(2)
  end

  it "catches up a due_soon reminder missed on an earlier day" do
    borrowing = borrowing_due(today + 2)

    send_reminders

    expect(enqueued_reminders).to eq([ reminder(:due_soon, borrowing) ])
  end

  it "skips borrowings due later, overdue, or already returned" do
    borrowing_due(today + 4)
    borrowing_due(today - 1)
    borrowing_due(today + 3, returned_at: Time.current)
    borrowing_due(today, returned_at: Time.current)

    expect(send_reminders).to eq(due_soon: 0, due_today: 0)
  end

  it "does not send a reminder claimed by an overlapping run between lookup and claim" do
    borrowing_due(today + 3)
    # rubocop:disable RSpec/AnyInstance -- the relation is built inside the service
    allow_any_instance_of(ActiveRecord::Relation).to receive(:find_each).and_wrap_original do |original, &block|
      next original.call unless block # enumerator form; iterating it calls find_each again with a block

      original.call do |borrowing|
        Borrowing.where(id: borrowing.id).update_all(due_soon_reminder_sent_at: 1.minute.ago) # the other run
        block.call(borrowing)
      end
    end
    # rubocop:enable RSpec/AnyInstance

    expect(send_reminders).to include(due_soon: 0)
    expect(enqueued_reminders).to be_empty
  end
end
