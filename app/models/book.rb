class Book < ApplicationRecord
  has_many :borrowings, -> { order(borrowed_at: :desc, id: :desc) }, dependent: :restrict_with_exception, inverse_of: :book
  has_one :active_borrowing, -> { active }, class_name: "Borrowing", inverse_of: :book

  scope :kept, -> { where(discarded_at: nil) }

  # The way to look a book up: deleted books are "not found".
  def self.find_kept!(serial_number) = kept.find_by!(serial_number:)

  normalizes :title, :author, with: ->(value) { value.squish }

  validates :serial_number, presence: true, format: { with: LibraryNumber::FORMAT }, uniqueness: true
  validates :title, :author, presence: true, length: { maximum: 255 }

  def borrowed? = active_borrowing.present?

  def status = borrowed? ? "borrowed" : "available"

  def to_param = serial_number

  def discarded? = discarded_at.present?

  # Soft delete: the book disappears from the catalog, its borrowing history stays.
  def discard! = update!(discarded_at: Time.current)

  # Row lock for services that change the book's state, so they serialize with
  # each other. lock! reloads, so the block sees committed state; a book deleted
  # by a concurrent request is "not found".
  def with_kept_lock(&)
    with_lock do
      raise ActiveRecord::RecordNotFound.new("Book was deleted", self.class.name) if discarded?

      yield
    end
  end
end
