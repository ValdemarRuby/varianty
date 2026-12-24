class Question < ApplicationRecord
  # Stored value => name shown in the admin area, in display order.
  CATEGORIES = {
    "christmas" => "Різдво",
    "new_year" => "Новий Рік",
    "general" => "General",
    "test" => "Тест"
  }.freeze

  belongs_to :game, optional: true

  validates :prompt, presence: true
  validates :correct_answer, presence: true
  validates :wrong_answer, presence: true
  validates :category, inclusion: { in: CATEGORIES.keys }
  validates :position, numericality: { only_integer: true, in: 1..10_000 }, allow_nil: true
  validate :answers_differ

  scope :global, -> { where(game_id: nil) }

  # Numbered questions first, in order; the rest follow at random.
  # With equal numbers, the question added earlier goes first.
  scope :in_game_order, -> {
    order(Arel.sql("questions.position ASC NULLS LAST, CASE WHEN questions.position IS NULL THEN RANDOM() END, questions.id"))
  }

  # Questions of a category; without one, everything except the test questions.
  scope :for_category, ->(category) {
    category.present? ? where(category: category) : where.not(category: "test")
  }

  # Global questions of the game's category that it hasn't used yet.
  def self.available_for(game)
    global.for_category(game.category).where.not(id: game.rounds.select(:question_id))
  end

  # Next question, or nil when they have run out. Read from the database every
  # time, so changing the order affects a running game.
  def self.pick_for(game)
    available_for(game).in_game_order.first
  end

  private

  def answers_differ
    return if wrong_answer.blank? || Answer.normalize(wrong_answer) != Answer.normalize(correct_answer)

    errors.add(:base, "Правильна й неправильна відповіді мають відрізнятися.")
  end
end
