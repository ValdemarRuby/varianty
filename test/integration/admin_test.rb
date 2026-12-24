require "test_helper"

class AdminTest < ActionDispatch::IntegrationTest
  # In test env the admin password falls back to "admin" (see Admin::BaseController),
  # unless ENV["ADMIN_PASSWORD"] is set. We set it explicitly for determinism.
  setup do
    @prev = ENV["ADMIN_PASSWORD"]
    ENV["ADMIN_PASSWORD"] = "secret-admin"
  end

  teardown do
    ENV["ADMIN_PASSWORD"] = @prev
  end

  test "admin area requires login" do
    get admin_questions_path
    assert_response :redirect
    assert_redirected_to admin_login_path
  end

  test "wrong admin password is rejected" do
    post admin_login_path, params: { password: "nope" }
    assert_response :unprocessable_content
  end

  test "correct admin password grants access" do
    post admin_login_path, params: { password: "secret-admin" }
    assert_response :see_other
    follow_redirect!
    assert_response :success
  end

  test "admin can create a question" do
    post admin_login_path, params: { password: "secret-admin" }
    assert_difference "Question.global.count", 1 do
      post admin_questions_path, params: {
        question: { prompt: "Нове питання?", correct_answer: "Відповідь", wrong_answer: "Не та", category: "general" }
      }
    end
    assert_response :see_other
  end

  test "admin can update and delete a question" do
    post admin_login_path, params: { password: "secret-admin" }
    q = Question.create!(prompt: "Старе", correct_answer: "X", wrong_answer: "Z", category: "general")

    patch admin_question_path(q), params: { question: { prompt: "Оновлене", correct_answer: "Y" } }
    assert_response :see_other
    assert_equal "Оновлене", q.reload.prompt

    assert_difference "Question.global.count", -1 do
      delete admin_question_path(q)
    end
    assert_response :see_other
  end

  test "invalid question is rejected" do
    post admin_login_path, params: { password: "secret-admin" }
    assert_no_difference "Question.count" do
      post admin_questions_path, params: { question: { prompt: "", correct_answer: "", wrong_answer: "" } }
    end
    assert_response :unprocessable_content
  end

  test "games list requires admin login" do
    get admin_games_path
    assert_redirected_to admin_login_path
  end

  test "games list opens when there are no games" do
    post admin_login_path, params: { password: "secret-admin" }
    get admin_games_path
    assert_response :success
    assert_match "Ще не створено", response.body
  end

  test "admin sees every game with host, players, scores and questions" do
    host = create_user("Ведуча")
    player = create_user("Гравець")
    game = Game.create!(host: host, status: "in_progress", current_round_number: 1)
    game.game_players.create!(user: host)
    game.game_players.create!(user: player, score: 7)
    game.rounds.create!(question: questions(:octopus), number: 1)
    other = Game.create!(host: player)

    post admin_login_path, params: { password: "secret-admin" }
    get admin_games_path

    assert_response :success
    [game.code, other.code, "Ведуча", "Гравець", "7 б.", questions(:octopus).prompt].each do |text|
      assert_match text, response.body
    end
  end

  test "deleting a game removes everything in it but keeps accounts, questions and other games" do
    host = create_user("Ведуча")
    player = create_user("Гравець")
    game = Game.create!(host: host)
    [host, player].each { |u| game.game_players.create!(user: u) }
    round = RoundBuilder.call(game)
    round.start_writing!
    round.answers.create!(user: player, text: "вигадка", kind: "player")
    VotingPreparer.call(round)
    round.start_voting!
    round.votes.create!(user: player, answer: round.truth_answer)
    other = Game.create!(host: host)

    post admin_login_path, params: { password: "secret-admin" }
    assert_no_difference ["User.count", "Question.count"] do
      delete admin_game_path(game)
    end

    assert_redirected_to admin_games_path
    assert_equal [other], Game.all.to_a
    assert_equal [0, 0, 0, 0], [GamePlayer, Round, Answer, Vote].map(&:count)
  end

  test "a game cannot be deleted without admin login" do
    game = Game.create!(host: create_user("Ведуча"))
    delete admin_game_path(game)
    assert_redirected_to admin_login_path
    assert Game.exists?(game.id)
  end

  test "a question needs a wrong answer that differs from the correct one" do
    post admin_login_path, params: { password: "secret-admin" }
    ["", " три. "].each do |wrong|
      assert_no_difference "Question.count" do
        post admin_questions_path, params: {
          question: { prompt: "Скільки?", correct_answer: "Три", wrong_answer: wrong }
        }
      end
      assert_response :unprocessable_content
    end
  end

  test "a new question can be put into one of the categories" do
    post admin_login_path, params: { password: "secret-admin" }
    get admin_questions_path
    assert_equal ["Різдво", "Новий Рік", "General", "Тест"], css_select("select[name='question[category]'] option").map(&:text)

    attrs = { prompt: "Коли бʼють куранти?", correct_answer: "Опівночі", wrong_answer: "Опівдні" }
    post admin_questions_path, params: { question: attrs.merge(category: "new_year") }
    assert_equal "new_year", Question.find_by!(prompt: attrs[:prompt]).category
    get admin_questions_path
    assert_select "h3", text: /Новий Рік/

    assert_no_difference "Question.count" do
      post admin_questions_path, params: { question: attrs.merge(category: "words") }
    end
    assert_response :unprocessable_content
  end
end
