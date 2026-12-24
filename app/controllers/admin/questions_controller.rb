module Admin
  class QuestionsController < BaseController
    before_action :set_question, only: [:edit, :update, :move, :destroy]

    def index
      @questions = ordered_questions
      @question = Question.new
    end

    def create
      @question = Question.new(question_params.merge(game_id: nil))
      if @question.save
        redirect_to admin_questions_path, notice: "Питання додано.", status: :see_other
      else
        @questions = ordered_questions
        render :index, status: :unprocessable_content
      end
    end

    def edit
    end

    def update
      if @question.update(question_params)
        redirect_to admin_questions_path, notice: "Питання оновлено.", status: :see_other
      else
        render :edit, status: :unprocessable_content
      end
    end

    # Quick change of the order from the list. Skips the other checks, so it also
    # works for older questions that don't have a wrong answer yet.
    def move
      before = Question.global.pluck(:id, :position).to_h
      @question.position = params[:position].presence
      @question.validate
      valid = @question.errors[:position].empty?
      @question.save!(validate: false) if valid

      respond_to do |format|
        format.html { redirect_to admin_questions_path, status: :see_other }
        format.turbo_stream do
          @questions = ordered_questions.to_a
          # A taken number pushes others down, so their numbers are refreshed too.
          # The edited field already shows the right number, unless it was refused.
          @changed = @questions.select { |q| q.id == @question.id ? !valid : q.position != before[q.id] }
        end
      end
    end

    def destroy
      @question.destroy
      redirect_to admin_questions_path, notice: "Питання видалено.", status: :see_other
    rescue ActiveRecord::InvalidForeignKey
      redirect_to admin_questions_path, status: :see_other,
                  alert: "Це питання вже було в грі. Спершу видаліть ту гру на вкладці «Ігри»."
    end

    private

    def ordered_questions
      Question.global.order(Arel.sql("questions.position ASC NULLS LAST, questions.id"))
    end

    def set_question
      @question = Question.global.find(params[:id])
    end

    def question_params
      params.require(:question).permit(:prompt, :correct_answer, :wrong_answer, :category, :position)
    end
  end
end
