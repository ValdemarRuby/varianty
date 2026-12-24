class Game < ApplicationRecord
  STATUSES = %w[lobby in_progress finished].freeze

  belongs_to :host, class_name: "User"

  has_many :game_players, dependent: :destroy
  has_many :players, through: :game_players, source: :user
  has_many :rounds, dependent: :destroy
  has_many :questions, dependent: :nullify

  validates :code, presence: true, uniqueness: true
  validates :status, inclusion: { in: STATUSES }
  validates :category, inclusion: { in: Question::CATEGORIES.keys }, allow_nil: true
  validates :answer_seconds, :voting_seconds, numericality: { greater_than: 0 }

  before_validation :assign_code, on: :create

  MAX_PLAYERS = 15

  def current_round
    rounds.find_by(number: current_round_number)
  end

  def lobby? = status == "lobby"
  def in_progress? = status == "in_progress"
  def finished? = status == "finished"

  def can_add_player?
    lobby? && game_players.where.not(user_id: host_id).count < MAX_PLAYERS # the host doesn't take a place
  end

  def leaderboard
    game_players.includes(:user).sort_by(&:standing_key)
  end

  # Everyone with the top score, so a tie has several winners.
  def winners
    standings = leaderboard.reject { |gp| gp.user_id == host_id }
    standings.select { |gp| gp.score == standings.first.score }
  end

  # Returns the GamePlayer for a user, creating it if room allows (lobby only).
  def join!(user)
    gp = game_players.find_by(user: user)
    return gp if gp
    return nil unless can_add_player?
    game_players.create(user: user)
  end

  def stream_name = "game_#{id}"

  # Use the human code in URLs (/games/ABCD)
  def to_param = code

  private

  def assign_code
    return if code.present?
    loop do
      candidate = Array.new(4) { ("A".."Z").to_a.sample }.join
      unless Game.exists?(code: candidate)
        self.code = candidate
        break
      end
    end
  end
end
