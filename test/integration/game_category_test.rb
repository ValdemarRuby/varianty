require "test_helper"

class GameCategoryTest < ActionDispatch::IntegrationTest
  setup do
    @test_question = Question.create!(prompt: "Тестове?", correct_answer: "так", wrong_answer: "ні", category: "test")
    login_as("Ведуча")
  end

  def create_game(category)
    post games_path, params: { category: category }
    game = Game.order(:id).last
    game.game_players.create!(user: create_user("Гравець"))
    post start_game_game_path(game)
    game
  end

  test "categories are offered with counts and empty ones are disabled" do
    get root_path
    assert_select "select[name=category] option", text: "Усі категорії (2)"
    assert_select "select[name=category] option[value=christmas]", text: "Різдво (1)"
    assert_select "select[name=category] option[value=new_year][disabled]"
  end

  test "a game uses only questions of its category and stops when they run out" do
    game = create_game("christmas")
    assert_equal "christmas", game.category
    post next_round_game_path(game)
    round = game.reload.current_round
    assert_equal questions(:christmas_dish), round.question

    round.update!(phase: "results")
    get host_game_path(game)
    assert_match "закінчилися", response.body
    post next_round_game_path(game)
    assert_equal 1, game.reload.current_round_number
  end

  test "a game without a category uses everything except test questions" do
    game = create_game("")
    assert_nil game.category
    assert_equal [questions(:octopus), questions(:christmas_dish)].sort_by(&:id), Question.available_for(game).sort_by(&:id)
  end

  test "an empty category is explained to the host instead of failing" do
    game = create_game("new_year")
    get host_game_path(game)
    assert_match "немає питань", response.body
    post next_round_game_path(game)
    assert_nil game.reload.current_round
  end

  test "an unknown category does not create a game" do
    assert_no_difference "Game.count" do
      post games_path, params: { category: "words" }
    end
    assert_response :unprocessable_content
  end
end
