class User < ApplicationRecord
  has_secure_password

  has_one_attached :selfie

  has_many :game_players, dependent: :destroy
  has_many :games, through: :game_players
  has_many :hosted_games, class_name: "Game", foreign_key: :host_id, dependent: :destroy

  validates :name, presence: true, length: { minimum: 1, maximum: 40 }
  validates :normalized_name, uniqueness: true
  validates :password, length: { minimum: 3 }, allow_nil: true

  normalizes :name, with: ->(n) { n.strip }

  before_validation :set_normalized_name

  def self.find_by_name(name)
    find_by(normalized_name: name.to_s.strip.downcase)
  end

  def set_normalized_name
    self.normalized_name = name.to_s.strip.downcase
  end

  # Avatar fallback: colored initial when no selfie
  def initial
    name.to_s.strip.first&.upcase || "?"
  end

  def avatar_color
    colors = %w[#c0392b #27ae60 #2980b9 #8e44ad #d35400 #16a085 #2c3e50 #c0392b #e67e22 #1abc9c #9b59b6 #34495e]
    colors[name.to_s.bytes.sum % colors.length]
  end
end
