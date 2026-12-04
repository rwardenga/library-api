RSpec.describe BorrowingMailer do
  let(:reader) { create(:reader, name: "Anna Nowak", email: "anna@example.com") }
  let(:book) { create(:book, serial_number: "000001", title: "Solaris", author: "Stanisław Lem") }
  let(:borrowing) do
    create(:borrowing, book:, reader:, borrowed_at: Time.zone.parse("2026-11-07 10:00"), due_on: Date.new(2026, 12, 7))
  end

  shared_examples "a return reminder" do
    it "goes to the reader, from the library" do
      expect(mail.to).to eq([ "anna@example.com" ])
      expect(mail[:to].value).to eq("Anna Nowak <anna@example.com>")
      expect(mail[:from].value).to eq("City Library <library@example.com>")
    end

    it "describes the book and the due date, in text and HTML" do
      [ mail.text_part, mail.html_part ].each do |part|
        expect(part.body.decoded).to include("Solaris", "Stanisław Lem", "000001", "7 December 2026")
      end
    end

    it "is not sent when the book was returned in the meantime" do
      borrowing.update!(returned_at: Time.current)

      expect { mail.deliver_now }.not_to change(ActionMailer::Base.deliveries, :count)
    end
  end

  describe "#due_soon" do
    subject(:mail) { described_class.with(borrowing:).due_soon }

    it_behaves_like "a return reminder"

    it "names the due date in the subject" do
      expect(mail.subject).to eq('Reminder: "Solaris" is due on 7 December 2026')
    end
  end

  describe "#due_today" do
    subject(:mail) { described_class.with(borrowing:).due_today }

    it_behaves_like "a return reminder"

    it "says the book is due today" do
      expect(mail.subject).to eq('Reminder: "Solaris" is due today')
      expect(mail.text_part.body.decoded).to include("due today")
    end
  end
end
