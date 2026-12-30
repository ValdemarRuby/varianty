# Fun awards for the final screen, counted from finished rounds:
#  - top three: who chose wrong answers most often (the host's lie or the question's own one)
#  - top three: who gave the other players most points by believing their bluffs
#  - who believed one and the same player most often (at least twice)
#  - whose answers came fastest and slowest on average
# A tie gives an award to everyone in it. An award nobody earned is left out.
class GameAwards
  # winners: users, or [who believed, whom] pairs
  # times: how many times one believed the other, only for pairs
  # counts: [user, number] for each place of a top three
  # more: how many people share the last place shown but didn't fit
  Award = Struct.new(:icon, :title, :detail, :winners, :times, :counts, :more, keyword_init: true)
  TOP = 3

  def self.call(game)
    new(game).call
  end

  def initialize(game)
    @order = game.leaderboard.reject { |gp| gp.user_id == game.host_id }.map(&:user_id)
    @votes = Vote.joins(:round).where(rounds: { game_id: game.id, phase: "results" })
                 .includes(:user, answer: :user)
                 .select { |v| @order.include?(v.user_id) }
    @rounds_count = game.rounds.where(phase: "results").count
    @timed_answers = Answer.joins(:round).where(rounds: { game_id: game.id, phase: "results" })
                           .where(kind: %w[player player_matched]).where.not(submitted_ms: nil)
                           .includes(:user).select { |a| @order.include?(a.user_id) }
  end

  def call
    wrong = @votes.select { |v| v.answer.trap? || v.answer.host_decoy? }
    bluffs = @votes.select { |v| v.answer.player? }
    pairs = bluffs.select { |v| @order.include?(v.answer.user_id) }

    [
      top_award("🎣", "Головний улов вечора", "Скільки разів попалися", wrong.group_by(&:user)),
      top_award("🎁", "Найщедріше серце", "Скільки балів подарували", bluffs.group_by(&:user)),
      trust_award(pairs.group_by { |v| [v.user, v.answer.user] }),
      *speed_awards
    ].compact
  end

  private

  def trust_award(groups)
    times = groups.values.map(&:size).max.to_i
    return if times < 2

    winners = in_table_order(groups.select { |_, votes| votes.size == times }.keys)
    Award.new(icon: "💘", title: "Найміцніша довіра", detail: "Повірили #{times} #{times_word(times)}",
              winners: winners, times: times)
  end

  # The three people with the biggest numbers; equal ones go in the order of the table.
  def top_award(icon, title, detail, groups)
    return if groups.empty?

    ranking = groups.transform_values(&:size).sort_by { |user, count| [-count, @order.index(user.id)] }
    top = ranking.first(TOP)
    more = ranking.drop(TOP).count { |_, count| count == top.last.last }
    Award.new(icon: icon, title: title, detail: detail, winners: top.map(&:first), counts: top, more: more)
  end

  # 2 рази, 5 разів, 21 раз
  def times_word(count)
    return "разів" if (11..14).cover?(count % 100)

    case count % 10
    when 1 then "раз"
    when 2..4 then "рази"
    else "разів"
    end
  end

  # Seconds per answer, on average. Only for those who answered in at least half
  # of the rounds, so one lucky quick answer doesn't win. Left out when everyone
  # is equally fast or there is nobody to compare with.
  def speed_awards
    seconds = @timed_answers.group_by(&:user)
                            .select { |_, answers| answers.size * 2 >= @rounds_count }
                            .transform_values { |answers| (answers.sum(&:submitted_ms) / 1000.0 / answers.size).round(1) }
    fastest, slowest = seconds.values.minmax
    return [] if fastest == slowest

    [["⚡", "Найшвидші пальці", fastest], ["🐢", "Найдовші роздуми", slowest]].map do |icon, title, time|
      Award.new(icon: icon, title: title, detail: "У середньому #{time.to_s.tr(".", ",")} с на відповідь",
                winners: in_table_order(seconds.select { |_, value| value == time }.keys))
    end
  end

  def in_table_order(winners)
    winners.sort_by { |w| (w.is_a?(Array) ? w : [w]).map { |user| @order.index(user.id) } }
  end
end
