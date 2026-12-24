# Starts a new round: picks a question, resets state, shows it without a timer.
class RoundBuilder
  def self.call(game)
    number = game.current_round_number + 1
    question = Question.pick_for(game)
    raise "Немає доступних питань" unless question

    round = game.rounds.create!(
      question: question,
      number: number,
      phase: "reading"
    )
    game.update!(current_round_number: number, status: "in_progress")
    round
  end
end
