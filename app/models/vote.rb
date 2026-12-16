class Vote < ApplicationRecord
  belongs_to :round
  belongs_to :user
  belongs_to :answer

  validates :user_id, uniqueness: { scope: :round_id }
  validate :not_own_answer

  private

  def not_own_answer
    if answer&.user_id.present? && answer.user_id == user_id
      errors.add(:answer, "не можна голосувати за свій варіант")
    end
  end
end
