class Borrowing < ApplicationRecord
  PERIOD = 30.days

  belongs_to :book
  belongs_to :reader

  scope :active, -> { where(returned_at: nil) }
  scope :returned, -> { where.not(returned_at: nil) }

  validates :borrowed_at, :due_on, presence: true
  validate :returned_after_borrowed

  def self.due_on_for(borrowed_at) = (borrowed_at + PERIOD).to_date

  def active? = returned_at.nil?

  private

  def returned_after_borrowed
    return if returned_at.nil? || borrowed_at.nil? || returned_at >= borrowed_at

    errors.add(:returned_at, :before_borrowed_at, message: "can't be before the borrow date")
  end
end
