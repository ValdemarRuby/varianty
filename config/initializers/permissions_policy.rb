# Allow camera for selfie capture
Rails.application.config.permissions_policy do |policy|
  policy.camera :self
end
