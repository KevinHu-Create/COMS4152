require_relative "boot"

require "rails/all"

Bundler.require(*Rails.groups)

module Server
  class Application < Rails::Application
    config.load_defaults 7.1

    # A Columbia course: "today", whether a talk has happened, and evaluation
    # deadlines follow New York time (timestamps are still stored in UTC).
    config.time_zone = "Eastern Time (US & Canada)"
    config.api_only = true
  end
end
