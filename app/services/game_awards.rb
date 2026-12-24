# Fun awards for the final screen, counted from the votes of finished rounds:
#  - who chose wrong answers most often (the host's lie or the question's own one)
#  - who gave the other players most points by believing their bluffs
#  - who believed one and the same player most often (at least twice)
# A tie gives an award to everyone in it. An award nobody earned is left out.
class GameAwards
  # winners: users, or [who believed, whom] pairs
  Award = Struct.new(:icon, :title, :detail, :winners, keyword_init: true)

  def self.call(game)
    new(game).call
  end

  def initialize(game)
    @order = game.leaderboard.reject { |gp| gp.user_id == game.host_id }.map(&:user_id)
    @votes = Vote.joins(:round).where(rounds: { game_id: game.id, phase: "results" })
                 .includes(:user, answer: :user)
                 .select { |v| @order.include?(v.user_id) }
  end

  def call
    wrong = @votes.select { |v| v.answer.trap? || v.answer.host_decoy? }
    bluffs = @votes.select { |v| v.answer.player? }
    pairs = bluffs.select { |v| @order.include?(v.answer.user_id) }

    [
      award("🎣", "Головний улов вечора", "Попадань на неправильну відповідь", wrong.group_by(&:user)),
      award("🎁", "Найщедріше серце", "Подаровано іншим балів", bluffs.group_by(&:user)),
      award("💘", "Найміцніша довіра", "Подаровано балів одній людині", pairs.group_by { |v| [v.user, v.answer.user] }, at_least: 2)
    ].compact
  end

  private

  def award(icon, title, label, groups, at_least: 1)
    best = groups.values.map(&:size).max.to_i
    return if best < at_least

    winners = groups.select { |_, votes| votes.size == best }.keys
    Award.new(icon: icon, title: title, detail: "#{label}: #{best}",
              winners: winners.sort_by { |w| Array(w).map { |user| @order.index(user.id) } })
  end
end
