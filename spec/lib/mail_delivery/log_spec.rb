RSpec.describe MailDelivery::Log do
  let(:output) { StringIO.new }
  let(:delivery) { described_class.new(logger: Logger.new(output)) }

  it "logs the recipients, subject and text body instead of sending" do
    mail = Mail.new(from: "library@example.com", to: "anna@example.com", subject: "Reminder")
    mail.text_part = Mail::Part.new(body: "Please return the book.")
    mail.html_part = Mail::Part.new(content_type: "text/html; charset=UTF-8", body: "<p>Please return the book.</p>")

    delivery.deliver!(mail)

    expect(output.string).to include(
      "To: anna@example.com", "Subject: Reminder", "Please return the book."
    ).and(satisfy { |log| !log.include?("<p>") })
  end
end
