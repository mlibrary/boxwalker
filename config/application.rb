require_relative "boot"

require "rails/all"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module Boxwalker
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 8.1

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.

    # CI test evaluates Traject configuration files as plain Ruby, not through a Traject Indexer, so ignore them in autoload
    config.autoload_lib(ignore: %w[assets tasks um_arclight/traject])

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    # config.time_zone = "Central Time (US & Canada)"
    # config.eager_load_paths << Rails.root.join("extras")

    config.settings = config_for(:settings)

    # Show 404 errors in the site layout (ErrorsController), like production.
    # Other errors use the static pages in public/.
    # If the query string can't be read (e.g. ?q=%FF), show the 404 page without it.
    # If the 404 page still fails, use public/404.html.
    config.exceptions_app = lambda do |env|
      static_pages = ActionDispatch::PublicExceptions.new(Rails.public_path)
      return static_pages.call(env) unless env["PATH_INFO"] == "/404"

      begin
        begin
          Rails.application.routes.call(env)
        rescue ActionController::BadRequest
          Rails.application.routes.call(env.merge("QUERY_STRING" => ""))
        end
      rescue StandardError => e
        Rails.logger.error("404 page failed to render, serving public/404.html: #{e.class}: #{e.message}")
        static_pages.call(env)
      end
    end
  end
end
