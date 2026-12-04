class Book < ApplicationRecord
  has_many :borrowings, dependent: :restrict_with_exception
  has_one :active_borrowing, -> { active }, class_name: "Borrowing", inverse_of: :book

  scope :kept, -> { where(discarded_at: nil) }

  normalizes :title, :author, with: ->(value) { value.squish }

  validates :serial_number, presence: true, format: { with: LibraryNumber::FORMAT }, uniqueness: true
  validates :title, :author, presence: true, length: { maximum: 255 }

  def borrowed? = active_borrowing.present?

  def status = borrowed? ? "borrowed" : "available"

  def to_param = serial_number

  def discarded? = discarded_at.present?

  # Soft delete: the book disappears from the catalog, its borrowing history stays.
  def discard! = update!(discarded_at: Time.current)
end
