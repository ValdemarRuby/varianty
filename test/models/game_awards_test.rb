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

  def awards = GameAwards.call(@game).to_h { |a| [a.icon, [a.winners, a.detail[/\d+/].to_i]] }

  test "one leader in each category" do
    play(@a => :trap, @b => @a, @c => @a)
    play(@a => :host_decoy, @b => @a, @c => :truth)
    play(@a => :truth, @b => @c, @c => :trap)

    assert_equal({ "🎣" => [[@a], 2], "🎁" => [[@b], 3], "💘" => [[[@b, @a]], 2] }, awards)
  end

  test "a tie shares the award, and believing somebody once is not a record" do
    play(@a => @b, @b => @a, @c => :truth)
    assert_equal({ "🎁" => [[@a, @b], 1] }, awards)
  end

  test "unfinished rounds and removed players do not count" do
    play(@a => :trap, @b => @a, @c => @a)
    play({ @b => :trap, @c => :trap }, "voting")
    @game.game_players.find_by!(user: @c).destroy!
    assert_equal({ "🎣" => [[@a], 1], "🎁" => [[@b], 1] }, awards)
  end

  test "no votes, no awards" do
    assert_empty GameAwards.call(@game)
  end
end
