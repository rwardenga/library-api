RSpec.describe Borrowings::SendRemindersJob do
  it "sends today's reminders" do
    allow(Borrowings::SendReminders).to receive(:call).and_return(due_soon: 0, due_today: 0)

    described_class.perform_now

    expect(Borrowings::SendReminders).to have_received(:call)
  end

  it "is scheduled daily at 8:00 library time" do
    task = YAML.safe_load(Rails.root.join("config/recurring.yml").read, aliases: true)
               .dig("production", "send_borrowing_reminders")

    expect(task).to eq("class" => described_class.name, "schedule" => "0 8 * * * Europe/Warsaw")
  end
end
