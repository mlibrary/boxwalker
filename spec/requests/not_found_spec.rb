# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Not found pages", type: :request do
  # Render error pages the way production does, instead of the debug page.
  around do |example|
    env_config = Rails.application.env_config
    original = env_config["action_dispatch.show_detailed_exceptions"]
    env_config["action_dispatch.show_detailed_exceptions"] = false
    example.run
  ensure
    env_config["action_dispatch.show_detailed_exceptions"] = original
  end

  before do
    # CI specs run without built CSS or Solr
    allow_any_instance_of(ActionView::Base).to receive(:stylesheet_link_tag).and_return("")
    allow_any_instance_of(Blacklight::SearchService).to receive(:fetch)
      .and_raise(Blacklight::Exceptions::RecordNotFound)
  end

  it "renders the site's not found page for a missing finding aid" do
    get "/catalog/umich-wcl-m-54gerr"

    expect(response).to have_http_status(:not_found)
    expect(response.body).to include("Page not found", "Finding Aids homepage", 'src="/catalog/suggest"', 'id="q"')
  end

  it "renders the not found page for an unknown path" do
    get "/no-such-page"

    expect(response).to have_http_status(:not_found)
    expect(response.body).to include("Page not found")
  end

  it "returns an empty 404 to non-HTML requests" do
    get "/catalog/umich-wcl-m-54gerr", headers: { "Accept" => "application/json" }

    expect(response).to have_http_status(:not_found)
    expect(response.body).to be_empty
  end

  it "renders the not found page when the query string can't be parsed" do
    get "/no-such-page?q=%FF"

    expect(response).to have_http_status(:not_found)
    expect(response.body).to include("Page not found")
  end

  it "falls back to the static 404 page when the not found page fails" do
    allow_any_instance_of(ErrorsController).to receive(:not_found).and_raise(StandardError)

    get "/no-such-page"

    expect(response).to have_http_status(:not_found)
    expect(response.body).to include("The page you were looking for doesn't exist")
  end
end
