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

  # Every apostrophe and quote mark that phones put in: ' ’ ʼ ` ´ " « » „ “ ” and so on.
  QUOTES = /['"`\u00B4\u00AB\u00BB\u02B9\u02BB\u02BC\u02BD\u02C8\u2018-\u201F\u2032\u2033\u2035\u2039\u203A\uFF07\uFF02]/

  # The text as it is compared with the correct answer. Letter case, apostrophes,
  # quote marks, extra spaces, the kind of dash and the final punctuation don't matter.
  def self.normalize(text)
    text.to_s.gsub(QUOTES, "").unicode_normalize(:nfkc).downcase
        .gsub(/[\u2010-\u2015\u2212]/, "-")
        .gsub(/(?<=[[:alnum:]])[[:space:]]*-[[:space:]]*(?=[[:alnum:]])/, " ") # "будь-хто" = "будь хто", but "-5" is not "5"
        .gsub(/[[:space:]]+/, " ")
        .sub(/[[:space:].!?,;:]+\z/, "").strip
  end
end
