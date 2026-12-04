RSpec.describe Books::Create do
  it "adds a book, normalizing whitespace" do
    book = described_class.call(serial_number: "123456", title: "  Solaris ", author: "Stanisław  Lem")

    expect(book).to be_persisted.and have_attributes(serial_number: "123456", title: "Solaris", author: "Stanisław Lem")
  end

  it "rejects a serial number taken by a deleted book" do
    create(:book, :discarded, serial_number: "123456")

    expect { described_class.call(serial_number: "123456", title: "T", author: "A") }
      .to raise_error(ActiveRecord::RecordInvalid) { |error| expect(error.record.errors.details).to eq(serial_number: [ { error: :taken, value: "123456" } ]) }
  end

  it "reports a serial number taken by a concurrent request as a validation error" do
    create(:book, serial_number: "123456")
    # Simulates the race: our uniqueness check ran before the other request's insert.
    uniqueness = Book.validators_on(:serial_number).grep(ActiveRecord::Validations::UniquenessValidator).sole
    allow(uniqueness).to receive(:validate_each)

    expect { described_class.call(serial_number: "123456", title: "T", author: "A") }
      .to raise_error(ActiveRecord::RecordInvalid) { |error| expect(error.record.errors.details).to eq(serial_number: [ { error: :taken } ]) }
  end
end
