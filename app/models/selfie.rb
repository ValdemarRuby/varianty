# A player's photo, stored in the database.
class Selfie < ApplicationRecord
  # Formats every browser can show. HEIC is left out on purpose: Chrome can't
  # display it, and iPhones convert to JPEG when HEIC isn't accepted.
  TYPES = %w[image/jpeg image/png image/webp].freeze
  MAX_SIZE = 10.megabytes

  belongs_to :user

  validates :content_type, inclusion: { in: TYPES }
  validates :data, presence: true

  # Address that can't be guessed. It changes with the photo, so browsers can cache it.
  def path
    Rails.application.routes.url_helpers.selfie_path(signed_id(purpose: :avatar), v: updated_at.to_i)
  end
end
