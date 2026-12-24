require "test_helper"

class GameFlowTest < ActionDispatch::IntegrationTest
  setup do
    @host = create_user("Ведучий", "secret")
  end

  test "creating a game redirects to host panel with 303 (not Turbo 204)" do
    login_as("Ведучий")
    assert_difference "Game.count", 1 do
      post games_path
    end
    # The Turbo bug produced 204; the fix makes this a proper 303 redirect.
    assert_response :see_other
    game = Game.last
    assert_equal @host.id, game.host_id
    assert_redirected_to host_game_path(game)
  end

  test "host responds with full HTML even when Turbo requests a stream (regression for 204 bug)" do
    login_as("Ведучий")
    post games_path
    game = Game.last
    # Simulate Turbo Drive's Accept header for a navigation fetch.
    get host_game_path(game), headers: { "Accept" => "text/vnd.turbo-stream.html, text/html, application/xhtml+xml" }
    assert_response :success
    assert_match game.code, response.body
    assert_match "text/html", response.media_type.to_s
  end

  test "host panel renders a full HTML page" do
    login_as("Ведучий")
    post games_path
    game = Game.last
    get host_game_path(game)
    assert_response :success
    assert_match "Ведучий", response.body
    assert_match game.code, response.body
  end

  test "projector screen renders publicly without login" do
    login_as("Ведучий")
    post games_path
    game = Game.last
    # New session with no login — screen is public by code
    reset!
    get screen_game_path(game)
    assert_response :success
  end

  test "screen in lobby shows a QR code (SVG) and the join code" do
    login_as("Ведучий")
    post games_path
    game = Game.last
    get screen_game_path(game)
    assert_response :success
    assert_match "<svg", response.body           # QR rendered as SVG
    assert_match game.code, response.body         # join code shown
  end

  test "non-host cannot open the host panel" do
    login_as("Ведучий")
    post games_path
    game = Game.last
    # someone else logs in
    other = create_user("Чужий", "secret")
    reset!
    login_as("Чужий")
    get host_game_path(game)
    assert_response :redirect
    follow_redirect!
    assert_match "Лише ведучий", response.body
  end

  test "play surface requires having joined the game" do
    login_as("Ведучий")
    post games_path
    game = Game.last
    # a logged-in user who hasn't joined is redirected to join
    other = create_user("Глядач", "secret")
    reset!
    login_as("Глядач")
    get play_game_path(game)
    assert_response :redirect
    assert_redirected_to join_path(game.code)
  end

  test "game code is a unique 4-letter uppercase string" do
    login_as("Ведучий")
    post games_path
    game = Game.last
    assert_match(/\A[A-Z]{4}\z/, game.code)
  end

  test "home page lists the host's own games with links to open them" do
    mine = [Game.create!(host: @host), Game.create!(host: @host, status: "finished")]
    other = Game.create!(host: create_user("Інший"))

    login_as("Ведучий")
    get root_path
    assert_response :success
    mine.each { |game| assert_select "a[href=?]", host_game_path(game), text: "Відкрити" }
    assert_select "a[href=?]", host_game_path(other), count: 0
  end

  test "home page has no games section before the first game" do
    login_as("Ведучий")
    get root_path
    assert_response :success
    assert_no_match "Мої ігри", response.body
  end

  test "host can delete own finished games from the home page, but not running ones" do
    finished = Game.create!(host: @host, status: "finished")
    running = Game.create!(host: @host, status: "in_progress")

    login_as("Ведучий")
    get root_path
    assert_select "form[action=?]", game_path(finished)
    assert_select "form[action=?]", game_path(running), count: 0

    delete game_path(finished)
    assert_redirected_to root_path
    delete game_path(running)
    assert_equal [running], Game.all.to_a
  end

  test "nobody else can delete a finished game" do
    game = Game.create!(host: @host, status: "finished")
    delete game_path(game)
    login_as("Чужий")
    delete game_path(game)
    assert Game.exists?(game.id)
  end
end
