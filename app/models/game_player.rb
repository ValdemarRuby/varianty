class GamePlayer < ApplicationRecord
  belongs_to :game
  belongs_to :user

  validates :user_id, uniqueness: { scope: :game_id }

  UKRAINIAN_ALPHABET = "абвгґдеєжзиіїйклмнопрстуфхцчшщьюя".freeze

  delegate :name, :selfie, :initial, :avatar_color, to: :user

  # Sort order: most points first, then by name alphabetically.
  def standing_key
    [-score, name_key]
  end

  private

  # Plain string comparison puts ґ, є, і, ї after я, so letters are compared
  # by their place in the Ukrainian alphabet. Latin names come first.
  def name_key
    name.to_s.downcase.chars.map { |c| (i = UKRAINIAN_ALPHABET.index(c)) ? 1000 + i : c.ord }
  end
end
