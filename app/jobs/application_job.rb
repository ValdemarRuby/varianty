class ApplicationJob < ActiveJob::Base
  # The game was deleted while its timer was running.
  discard_on ActiveJob::DeserializationError
end
