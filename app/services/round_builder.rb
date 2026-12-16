# Starts a new round: picks a question, resets state, sets writing phase.
class RoundBuilder
  def self.call(game)
    number = game.current_round_number + 1
    question = Question.pick_for(game)
    raise "Немає доступних питань" unless question

    round = game.rounds.create!(
      question: question,
      number: number,
      phase: "writing",
      phase_started_at: Time.current
    )
    game.update!(current_round_number: number, status: "in_progress")
    round
  end
end
