# Sends a player's photo from the database.
class SelfiesController < ApplicationController
  def show
    selfie = Selfie.find_signed(params[:id], purpose: :avatar)
    return head :not_found unless selfie

    expires_in 1.year
    send_data selfie.data, type: selfie.content_type, disposition: "inline"
  end
end
