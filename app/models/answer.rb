class Answer < ApplicationRecord
  KINDS = %w[player truth host_decoy trap player_matched].freeze

  belongs_to :round
  belongs_to :user, optional: true  # truth/host_decoy/trap have no owning player

  has_many :votes, dependent: :destroy

  validates :text, presence: true
  validates :kind, inclusion: { in: KINDS }

  scope :votable, -> { where.not(kind: "player_matched") }

  def truth? = kind == "truth"
  def player? = kind == "player"
  def host_decoy? = kind == "host_decoy"
  def trap? = kind == "trap" # the question's own wrong answer

  def vote_count
    votes.count
  end

  # Normalized text for truth-matching comparison
  def self.normalize(text)
    text.to_s.strip.downcase.gsub(/[[:space:]]+/, " ").gsub(/[.!?,;:]+$/, "")
  end
end
