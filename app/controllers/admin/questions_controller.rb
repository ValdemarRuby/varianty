module Admin
  class QuestionsController < BaseController
    before_action :set_question, only: [:edit, :update, :destroy]

    def index
      @questions = Question.global.order(category: :asc, id: :asc)
      @question = Question.new
    end

    def create
      @question = Question.new(question_params.merge(game_id: nil))
      if @question.save
        redirect_to admin_questions_path, notice: "Питання додано.", status: :see_other
      else
        @questions = Question.global.order(category: :asc, id: :asc)
        render :index, status: :unprocessable_entity
      end
    end

    def edit
    end

    def update
      if @question.update(question_params)
        redirect_to admin_questions_path, notice: "Питання оновлено.", status: :see_other
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def destroy
      @question.destroy
      redirect_to admin_questions_path, notice: "Питання видалено.", status: :see_other
    end

    private

    def set_question
      @question = Question.global.find(params[:id])
    end

    def question_params
      params.require(:question).permit(:prompt, :correct_answer, :category)
    end
  end
end
