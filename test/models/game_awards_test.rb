require "test_helper"

class GameAwardsTest < ActiveSupport::TestCase
  setup do
    @host, @a, @b, @c = %w[Ведуча Андрій Богдан Віра].map { |name| create_user(name) }
    @game = Game.create!(host: @host, status: "in_progress")
    [@host, @a, @b, @c].each { |u| @game.game_players.create!(user: u) }
  end

  # votes: { voter => :truth, :trap, :host_decoy or the player whose bluff they chose }
  def play(votes, phase = "results")
    round = @game.rounds.create!(question: questions(:octopus), number: @game.rounds.count + 1, phase: phase)
    options = %w[truth trap host_decoy].to_h { |kind| [kind.to_sym, round.answers.create!(text: kind, kind: kind)] }
    [@a, @b, @c].each { |u| options[u] = round.answers.create!(user: u, text: "брехня #{u.name}", kind: "player") }
    votes.each { |voter, choice| round.votes.create!(user: voter, answer: options.fetch(choice)) }
  end

  def awards = GameAwards.call(@game).to_h { |a| [a.icon, a.counts || [a.winners, a.times]] }

  test "people are ranked by their numbers" do
    play(@a => :trap, @b => @a, @c => @a)
    play(@a => :host_decoy, @b => @a, @c => :truth)
    play(@a => :truth, @b => @c, @c => :trap)

    assert_equal({ "🎣" => [[@a, 2], [@c, 1]], "🎁" => [[@b, 3], [@c, 1]], "💘" => [[[@b, @a]], 2] }, awards)
  end

  test "a top three, and those who share the last place are counted" do
    extra = %w[Галина Дмитро].map { |name| create_user(name).tap { |u| @game.game_players.create!(user: u) } }
    play(@c => :trap, @a => :trap, @b => :trap, extra[0] => :trap, extra[1] => :truth)
    play(@c => :trap)
    award = GameAwards.call(@game).find { |a| a.icon == "🎣" }
    assert_equal [[@c, 2], [@a, 1], [@b, 1]], award.counts
    assert_equal 1, award.more
  end

  test "the strongest trust says how many times" do
    2.times { play(@b => @a) }
    award = -> { GameAwards.call(@game).find { |a| a.icon == "💘" } }
    assert_equal [2, "Повірили 2 рази"], [award.call.times, award.call.detail]
    3.times { play(@b => @a) }
    assert_equal [5, "Повірили 5 разів"], [award.call.times, award.call.detail]
  end

  test "a tie shares the award, and believing somebody once is not a record" do
    play(@a => @b, @b => @a, @c => :truth)
    assert_equal({ "🎁" => [[@a, 1], [@b, 1]] }, awards)
  end

  test "unfinished rounds and removed players do not count" do
    play(@a => :trap, @b => @a, @c => @a)
    play({ @b => :trap, @c => :trap }, "voting")
    @game.game_players.find_by!(user: @c).destroy!
    assert_equal({ "🎣" => [[@a, 1]], "🎁" => [[@b, 1]] }, awards)
  end

  # seconds: one hash per round, { player => how long they were writing }
  def play_timed(*rounds, phase: "results")
    rounds.each do |seconds|
      round = @game.rounds.create!(question: questions(:octopus), number: @game.rounds.count + 1, phase: phase)
      seconds.each { |u, s| round.answers.create!(user: u, text: "брехня", kind: "player", submitted_ms: (s * 1000).to_i) }
    end
  end

  def speed = GameAwards.call(@game).select { |a| %w[⚡ 🐢].include?(a.icon) }.map { |a| [a.icon, a.winners, a.detail[/[\d,]+/]] }

  test "the fastest and the slowest on average" do
    play_timed({ @a => 5, @b => 10, @c => 28 }, { @a => 8, @b => 4, @c => 20 })
    play_timed({ @c => 1 }, phase: "voting")
    assert_equal [["⚡", [@a], "6,5"], ["🐢", [@c], "24,0"]], speed
  end

  test "one quick answer in a long game does not win, and a tie is shared" do
    play_timed({ @a => 9, @b => 9, @c => 1 }, { @a => 9, @b => 9 }, { @a => 9, @b => 9 })
    assert_empty speed
    play_timed({ @a => 9, @b => 9, @c => 25 })
    assert_equal [["⚡", [@a, @b], "9,0"], ["🐢", [@c], "13,0"]], speed
  end

  test "no votes, no awards" do
    assert_empty GameAwards.call(@game)
  end
end
