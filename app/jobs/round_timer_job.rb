# Runs when a phase's time is up. Does nothing if the round has moved on already.
class RoundTimerJob < ApplicationJob
  def perform(round, phase)
    return unless round.phase == phase

    VotingPreparer.call(round) if round.writing?
    GameBroadcaster.refresh(round.game) # after voting this closes the buttons on phones
  end
end
