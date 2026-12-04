RSpec.describe Reader do
  subject(:reader) { build(:reader) }

  describe "validations" do
    it { is_expected.to validate_presence_of(:card_number) }
    it { is_expected.to validate_presence_of(:name) }
    it { is_expected.to validate_presence_of(:email) }
    it { is_expected.to validate_length_of(:name).is_at_most(255) }
    it { is_expected.to validate_length_of(:email).is_at_most(255) }
    it { is_expected.to validate_uniqueness_of(:card_number).ignoring_case_sensitivity }
    it { is_expected.to allow_value("000042").for(:card_number) }
    it { is_expected.not_to allow_values("42", "abcdef").for(:card_number) }
    it { is_expected.to allow_value("jan.kowalski@example.com").for(:email) }
    it { is_expected.not_to allow_values("jan", "jan@", "@example.com").for(:email) }
  end

  it { is_expected.to have_many(:borrowings).dependent(:restrict_with_exception) }

  it "normalizes the email" do
    expect(build(:reader, email: "  Jan.Kowalski@Example.COM ").email).to eq("jan.kowalski@example.com")
  end

  it "rejects an email taken in a different case" do
    create(:reader, email: "jan@example.com")

    expect(build(:reader, email: "JAN@example.com")).not_to be_valid
  end

  describe "database constraints" do
    it "rejects a duplicate email regardless of case" do
      create(:reader, email: "jan@example.com")
      reader = build(:reader)

      expect { reader.save!(validate: false) && reader.update_column(:email, "JAN@example.com") }
        .to raise_error(ActiveRecord::RecordNotUnique)
    end

    it "rejects a malformed card number" do
      expect { create(:reader).update_column(:card_number, "1") }.to raise_error(ActiveRecord::CheckViolation)
    end

    it "rejects an empty email" do
      expect { create(:reader).update_column(:email, "") }.to raise_error(ActiveRecord::CheckViolation)
    end

    it "rejects an email longer than 255 characters" do
      expect { create(:reader).update_column(:email, "#{"a" * 244}@example.com") }.to raise_error(ActiveRecord::CheckViolation)
    end
  end
end
