class GamePlayer < ApplicationRecord
  belongs_to :game
  belongs_to :user

  validates :user_id, uniqueness: { scope: :game_id }

  delegate :name, :selfie, :initial, :avatar_color, to: :user
end
