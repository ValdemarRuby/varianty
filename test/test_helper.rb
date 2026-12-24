ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"
require_relative "support/compact_reporter"

module ActiveSupport
  class TestCase
    fixtures :all

    # Create a user with a known password (real bcrypt digest), idempotently.
    def create_user(name, password = "secret")
      User.find_by_name(name) || User.create!(name: name, password: password)
    end
  end
end

class ActionDispatch::IntegrationTest
  # Ensure the user exists (no duplicate), then log in via the form. Returns the User.
  def login_as(name, password = "secret")
    create_user(name, password)
    post login_path, params: { name: name, password: password }
    User.find_by_name(name)
  end
end
