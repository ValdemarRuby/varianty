source "https://rubygems.org"

ruby "3.3.6"

gem "rails", "~> 7.1.5"
gem "pg", "~> 1.5"
gem "puma", ">= 5.0"
gem "sprockets-rails"
gem "importmap-rails"
gem "turbo-rails"
gem "stimulus-rails"
gem "jbuilder"
gem "bcrypt", "~> 3.1.7"
gem "rqrcode", "~> 2.2"
gem "image_processing", "~> 1.2"
gem "tzinfo-data", platforms: %i[ windows jruby ]
gem "bootsnap", require: false

group :development, :test do
  gem "debug", platforms: %i[ mri windows ]
  # Loads environment variables from a local .env file (never committed).
  gem "dotenv-rails"
  # Rails 7.1 is incompatible with minitest 6.x; pin to the 5.x line.
  gem "minitest", "~> 5.25"
end

group :development do
  gem "web-console"
end
