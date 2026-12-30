require "test_helper"
require "turbo/broadcastable/test_helper"

class JoinFlowTest < ActionDispatch::IntegrationTest
  include Turbo::Broadcastable::TestHelper

  setup do
    # Host logs in (idempotent helper creates the account once) and makes a game.
    login_as("Господар")
    post games_path
    @game = Game.last
    reset! # fresh session for the joining player
  end

  def selfie_upload
    Rack::Test::UploadedFile.new(
      Rails.root.join("test/fixtures/files/selfie.png"), "image/png"
    )
  end

  test "join page loads from the game code" do
    get join_path(@game.code)
    assert_response :success
    assert_match @game.code, response.body
    assert_select "button[data-action=?]", "selfie#start"
    assert_select "input[type=file][name=selfie]"
  end

  test "joining with name, password and selfie creates a player and attaches selfie" do
    assert_difference -> { @game.game_players.count }, 1 do
      post join_create_path(@game.code), params: {
        name: "Гравчиня", password: "secret", selfie: selfie_upload
      }
    end
    assert_response :redirect
    user = User.find_by_name("Гравчиня")
    assert user.present?
    assert user.selfie, "селфі має бути прикріплене"
    assert_redirected_to play_game_path(@game)
  end

  test "the photo is kept in the database and shown from there" do
    post join_create_path(@game.code), params: { name: "Гравчиня", password: "secret", selfie: selfie_upload }
    photo = Rails.root.join("test/fixtures/files/selfie.png").binread
    selfie = User.find_by_name("Гравчиня").selfie
    assert_equal photo, Selfie.find(selfie.id).data

    get screen_game_path(@game)
    src = css_select("img.avatar-img").first["src"]
    assert_equal selfie.path, src
    get src
    assert_response :success
    assert_equal "image/png", response.media_type
    assert_equal photo, response.body.b

    get "/selfies/#{selfie.id}"
    assert_response :not_found
  end

  test "a new photo replaces the old one" do
    2.times { post join_create_path(@game.code), params: { name: "Гравчиня", password: "secret", selfie: selfie_upload } }
    assert_equal 1, Selfie.where(user: User.find_by_name("Гравчиня")).count
  end

  test "joining without selfie is rejected" do
    assert_no_difference -> { @game.game_players.count } do
      post join_create_path(@game.code), params: {
        name: "БезФото", password: "secret"
      }
    end
    assert_response :unprocessable_content
  end

  test "joining drops a snowflake on the screen, but only the first time" do
    join = -> do
      post join_create_path(@game.code), params: { name: "Сніжинка", password: "secret", selfie: selfie_upload }
    end

    streams = capture_turbo_stream_broadcasts(@game.stream_name, &join)
    assert_equal %w[flakes lobby_players lobby_count host_frame], streams.map { |s| s["target"] }
    assert_match "Сніжинка", streams.first.to_html

    assert_empty capture_turbo_stream_broadcasts(@game.stream_name, &join)
  end

  test "a HEIC photo is rejected because Chrome cannot show it" do
    heic = Rack::Test::UploadedFile.new(Rails.root.join("test/fixtures/files/selfie.png"), "image/heic")
    assert_no_difference ["User.count", "GamePlayer.count"] do
      post join_create_path(@game.code), params: { name: "Айфон", password: "secret", selfie: heic }
    end
    assert_response :unprocessable_content
    assert_match "JPG або PNG", response.body
  end

  test "host keeps the panel after joining as a player in the same browser" do
    login_as("Господар")
    post join_create_path(@game.code), params: { name: "Гравець", password: "secret", selfie: selfie_upload }

    get host_game_path(@game)
    assert_response :success

    player = @game.game_players.find_by!(user: User.find_by_name("Гравець"))
    delete game_player_path(@game, player)
    assert_redirected_to host_game_path(@game)
    assert_not GamePlayer.exists?(player.id)
  end

  test "the small QR code brings a player back without a form" do
    post join_create_path(@game.code), params: { name: "Гравчиня", password: "secret", selfie: selfie_upload }
    @game.update!(status: "in_progress")

    get screen_game_path(@game)
    assert_select ".corner-qr svg"

    get join_path(@game.code)
    assert_redirected_to play_game_path(@game)
    follow_redirect!
    assert_response :success

    # A shared phone: another player can still sign in.
    get join_path(@game.code, switch: 1)
    assert_response :success
  end

  test "a player comes back from another phone with the name and password only" do
    player = create_user("Гравчиня")
    @game.game_players.create!(user: player, score: 4)
    @game.update!(status: "in_progress")

    get join_path(@game.code)
    assert_select "input[name=selfie]", count: 0
    post join_create_path(@game.code), params: { name: "Гравчиня", password: "secret" }
    assert_redirected_to play_game_path(@game)
    assert_equal 4, @game.game_players.find_by!(user: player).score
  end

  test "nobody new can get in once the game has started" do
    @game.update!(status: "in_progress")
    assert_no_difference ["User.count", "GamePlayer.count"] do
      post join_create_path(@game.code), params: { name: "Новенький", password: "secret" }
    end
    assert_response :unprocessable_content
    assert_match "Невірне імʼя або пароль", response.body
  end

  test "the host can still open the join form in their own browser" do
    login_as("Господар")
    get join_path(@game.code)
    assert_response :success
  end

  test "logging out also ends host access" do
    login_as("Господар")
    delete logout_path
    get host_game_path(@game)
    assert_redirected_to login_path
  end
end
