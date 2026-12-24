require "test_helper"

class AuthenticationTest < ActionDispatch::IntegrationTest
  test "new name registers a new account and logs in" do
    assert_difference "User.count", 1 do
      post login_path, params: { name: "НовийГравець", password: "secret" }
    end
    assert_response :see_other
    # The account now exists (look it up directly, case-insensitively).
    assert User.find_by_name("новийгравець").present?,
           "акаунт мав бути створений"
    # And we are logged in: creating a game should work (requires login).
    post games_path
    assert_response :see_other
  end

  test "existing name with correct password logs in without creating a user" do
    create_user("Olena", "secret")
    assert_no_difference "User.count" do
      post login_path, params: { name: "Olena", password: "secret" }
    end
    assert_response :see_other
  end

  test "existing name with wrong password is rejected and does not log in" do
    create_user("Olena", "secret")
    post login_path, params: { name: "Olena", password: "wrong" }
    assert_response :unprocessable_content
    # Still not logged in: a login-required action must bounce to the login page.
    post games_path
    assert_redirected_to login_path
  end

  test "blank name or password is rejected" do
    post login_path, params: { name: "", password: "secret" }
    assert_response :unprocessable_content
    post login_path, params: { name: "Хтось", password: "" }
    assert_response :unprocessable_content
  end

  test "login lookup is case-insensitive on name" do
    create_user("Olena", "secret")
    assert_no_difference "User.count" do
      post login_path, params: { name: "olena", password: "secret" }
    end
    assert_response :see_other
  end

  test "logout clears the session" do
    login_as("Olena")
    # logged in: can create a game
    post games_path
    assert_response :see_other

    delete logout_path
    assert_response :see_other

    # after logout, a login-required action bounces to login
    post games_path
    assert_redirected_to login_path
  end
end
