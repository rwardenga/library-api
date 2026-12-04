class Reader < ApplicationRecord
  has_many :borrowings, dependent: :restrict_with_exception

  normalizes :name, with: ->(value) { value.squish }
  normalizes :email, with: ->(value) { value.strip.downcase }

  validates :card_number, presence: true, format: { with: LibraryNumber::FORMAT }, uniqueness: true
  validates :name, presence: true, length: { maximum: 255 }
  validates :email, presence: true, length: { maximum: 255 }, format: { with: URI::MailTo::EMAIL_REGEXP },
                    uniqueness: { case_sensitive: false }
end
