require "test_helper"

# A full round with 12 players, each on their own phone:
# 12 bluffs + the truth + the question's wrong answer + the host's decoy = 15 options.
class TwelvePlayersTest < ActionDispatch::IntegrationTest
  NAMES = %w[Андрій Богдан Віра Галина Дмитро Євген Жанна Зоя Іван Катерина Лариса Володимир-Святослав].freeze

  setup do
    login_as("Ведуча")
    post games_path
    @game = Game.order(:id).last
    @phones = NAMES.to_h { |name| [name, join_from_new_phone(name)] }
  end

  def selfie
    Rack::Test::UploadedFile.new(Rails.root.join("test/fixtures/files/selfie.png"), "image/png")
  end

  def join_from_new_phone(name)
    open_session.tap do |phone|
      phone.post join_create_path(@game.code), params: { name: name, password: "secret", selfie: selfie }
    end
  end

  def round = @game.reload.current_round

  def screen
    get screen_game_path(@game)
    assert_response :success
  end

  def start_first_round
    post start_game_game_path(@game)
    post next_round_game_path(@game)
    post start_timer_game_path(@game)
  end

  # Long answers, to be sure nothing gets cut off on the way.
  def bluff(name) = "Вигадка #{name} #{'дуже ' * 15}довга"

  def everyone_answers
    @phones.each { |name, phone| phone.post submit_answer_game_round_path(@game, round), params: { text: bluff(name) } }
  end

  def vote(name, answer)
    @phones[name].post vote_game_round_path(@game, round, answer_id: answer.id)
  end

  def bluff_of(name) = round.answers.find_by!(user: User.find_by_name(name))

  test "there is room for 15 players, but not for the 16th" do
    assert_equal 13, @game.game_players.count # 12 players and the host
    screen
    assert_select "#lobby_players .avatar", count: 12
    assert_select "#lobby_count", text: "12"

    %w[Марія Назар Олена].each { |name| join_from_new_phone(name) }
    assert_equal 16, @game.game_players.count
    screen
    assert_select "#lobby_players .avatar", count: 15

    extra = join_from_new_phone("Зайвий")
    assert_equal join_url(@game.code), extra.response.location
    assert_equal 16, @game.game_players.count
  end

  test "a full round with 12 players" do
    start_first_round
    screen
    assert_select ".waiting .avatar", count: 12

    post add_decoy_game_path(@game), params: { text: "Підступ ведучої" }
    @phones.first(11).each { |name, phone| phone.post submit_answer_game_round_path(@game, round), params: { text: bluff(name) } }
    screen
    assert_select ".avatar.answered", count: 11
    assert_select ".waiting .avatar", count: 1
    assert round.writing?

    @phones.values.last.post submit_answer_game_round_path(@game, round), params: { text: bluff(NAMES.last) }
    assert round.collected?

    # 15 options, on the screen and on every phone.
    post start_voting_game_path(@game)
    screen
    assert_select ".options.two-col .option", count: 15
    assert_equal (1..15).map(&:to_s), css_select(".option .num").map { |n| n.text.strip }
    NAMES.each { |name| assert_match bluff(name), response.body }
    @phones.each_value do |phone|
      phone.get play_game_path(@game)
      buttons = Nokogiri::HTML(phone.response.body).css(".opt-btn")
      assert_equal 15, buttons.size
      assert_equal 1, buttons.count { |b| b["disabled"] }, "лише власний варіант недоступний"
    end

    truth, trap, decoy = %w[truth trap host_decoy].map { |kind| round.answers.find_by!(kind: kind) }
    { "Андрій" => truth, "Богдан" => truth, "Віра" => truth, "Галина" => truth,
      "Дмитро" => trap, "Євген" => trap, "Жанна" => decoy,
      "Зоя" => bluff_of("Андрій"), "Іван" => bluff_of("Андрій"), "Катерина" => bluff_of("Богдан"),
      "Лариса" => bluff_of("Віра") }.each { |name, answer| vote(name, answer) }
    assert_not round.voting_finished?
    vote(NAMES.last, bluff_of("Андрій"))
    assert round.voting_finished?

    # Trap, decoy, Богдан and Віра (one vote each), Андрій (three), the truth.
    shown = []
    6.times do
      post reveal_game_path(@game), params: { token: round.reveal_token }
      screen
      shown << [round.reveal_answer.kind, css_select(".voters .avatar").size]
      get host_game_path(@game)
      assert_response :success
    end
    assert_equal [["trap", 2], ["host_decoy", 1], ["player", 1], ["player", 1], ["player", 3], ["truth", 4]], shown

    post reveal_game_path(@game), params: { token: round.reveal_token }
    assert round.results?
    screen
    assert_select ".board .row", count: 12
    rows = css_select(".board .row").map { |r| [r.at_css(".avatar-name").text, r.at_css(".pts").text.to_i] }
    assert_equal [["Андрій", 5], ["Богдан", 3], ["Віра", 3], ["Галина", 2],
                  ["Володимир-Святослав", 0], ["Зоя", 0], ["Іван", 0], ["Катерина", 0], ["Лариса", 0],
                  ["Дмитро", -1], ["Євген", -1], ["Жанна", -1]], rows

    post finish_game_path(@game)
    screen
    assert_select ".winner", text: /Андрій/
    # Nobody could believe the same player twice in one round. The speed awards
    # depend on how fast this test runs, so they are checked in GameAwardsTest.
    assert_equal ["🎣 Головний улов вечора", "🎁 Найщедріше серце"], css_select(".award-title").first(2).map { |t| t.text.strip }
    assert_select ".award-title", text: /Найміцніша довіра/, count: 0
    assert_equal %w[Дмитро Євген Жанна], css_select(".award").first.css(".avatar-name").map(&:text)
  end

  test "everyone fooled by the same answer: 11 avatars at once" do
    start_first_round
    everyone_answers
    post start_voting_game_path(@game)
    favourite = bluff_of("Андрій")
    vote("Андрій", round.truth_answer)
    (NAMES - ["Андрій"]).each { |name| vote(name, favourite) }

    2.times { post reveal_game_path(@game), params: { token: round.reveal_token } }
    screen
    assert_select ".reveal.bluff .points", text: "+11"
    assert_select ".voters.many .avatar", count: 11

    2.times { post reveal_game_path(@game), params: { token: round.reveal_token } }
    assert_equal 13, @game.game_players.find_by!(user: User.find_by_name("Андрій")).score
  end
end
