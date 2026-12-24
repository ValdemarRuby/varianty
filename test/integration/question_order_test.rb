require "test_helper"

class QuestionOrderTest < ActionDispatch::IntegrationTest
  setup do
    ENV["ADMIN_PASSWORD"], @prev = "secret-admin", ENV["ADMIN_PASSWORD"]
    @a, @b, @c = %w[A B C].map do |name|
      Question.create!(prompt: name, correct_answer: "так", wrong_answer: "ні")
    end
    @host = create_user("Ведуча")
    @game = Game.create!(host: @host, status: "in_progress")
    post admin_login_path, params: { password: "secret-admin" }
  end

  teardown { ENV["ADMIN_PASSWORD"] = @prev }

  def move(question, position)
    patch move_admin_question_path(question), params: { position: position }
    assert_redirected_to admin_questions_path
  end

  def next_prompt = RoundBuilder.call(@game).question.prompt

  test "numbered questions come first and in order, the rest after them" do
    move(@c, 1)
    move(@a, 2)
    assert_equal %w[C A], [next_prompt, next_prompt]
    assert_includes ["B", questions(:octopus).prompt, questions(:christmas_dish).prompt], next_prompt
  end

  test "changing the order during a game affects the next question" do
    move(@a, 1)
    move(@b, 2)
    move(@c, 3)
    assert_equal "A", next_prompt
    move(@c, 1)
    assert_equal %w[C B], [next_prompt, next_prompt]
  end

  test "setting a number never changes the numbers of other questions" do
    move(@a, 1)
    move(@b, 2)
    move(@c, 1)
    assert_equal [1, 2, 1], [@a, @b, @c].map { |q| q.reload.position }
    assert_equal %w[A C B], [next_prompt, next_prompt, next_prompt]
  end

  test "equal numbers are marked, but only inside one category" do
    @b.update!(category: "christmas")
    @a.update!(category: "general")
    @c.update!(category: "general")
    move(@a, 1)
    move(@b, 1)
    get admin_questions_path
    assert_select "#order_list .same-number", 0
    move(@c, 1)
    get admin_questions_path
    assert_select "#order_list .same-number", 2
  end

  test "the number can be cleared, and a wrong one is ignored" do
    move(@a, 5)
    move(@a, -3)
    assert_equal 5, @a.reload.position
    move(@a, "")
    assert_nil @a.reload.position
  end

  test "older questions without a wrong answer can be ordered too" do
    @a.update_column(:wrong_answer, nil)
    move(@a, 1)
    assert_equal 1, @a.reload.position
    get admin_questions_path
    assert_response :success
    assert_select "input.order-input[value='1']"
  end

  test "a new number updates only the order list, without reloading the page" do
    move(@a, 1)
    patch move_admin_question_path(@b), params: { position: 1 }, as: :turbo_stream
    assert_response :success
    assert_equal [1, 1], [@a, @b].map { |q| q.reload.position }
    assert_select "turbo-stream[action='update'][target='order_list']", 1
    assert_select "turbo-stream", 1
  end

  test "a refused number is put back in the field" do
    move(@a, 5)
    patch move_admin_question_path(@a), params: { position: -3 }, as: :turbo_stream
    assert_select "turbo-stream[target='order_input_#{@a.id}']", 1
    assert_match 'value="5"', response.body
  end

  test "deleting a question that was already played explains why it can't be deleted" do
    move(@a, 1)
    next_prompt
    delete admin_question_path(@a)
    assert_redirected_to admin_questions_path
    assert_match "вже було в грі", flash[:alert]
  end
end
