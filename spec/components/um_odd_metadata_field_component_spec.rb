# frozen_string_literal: true

require "rails_helper"

RSpec.describe UmOddMetadataFieldComponent, type: :component do
  include ViewComponent::TestHelpers

  it "renders the field without a heading" do
    document = SolrDocument.new(
      "id" => "x",
      "odd_html_tesm" => [ "<p>Some content</p>" ]
    )
    presenter = Blacklight::FieldPresenter.new(
      vc_test_controller.view_context,
      document,
      Blacklight::Configuration::Field.new(
        display_label: "odd",
        key: "odd",
        field: "odd_html_tesm",
        helper_method: :render_html_tags
      )
    )
    component = described_class.new(field: presenter)
    render_inline(component)

    expect(page).to have_css("p", text: "Some content")
  end

  it "renders with a heading" do
    document = SolrDocument.new(
      "id" => "x",
      "odd_html_tesm" => [ "<p>Some content</p>" ],
      "odd_heading_ssm" => [ "Some heading" ]
    )
    presenter = Blacklight::FieldPresenter.new(
      vc_test_controller.view_context,
      document,
      Blacklight::Configuration::Field.new(
        display_label: "odd",
        key: "odd",
        field: "odd_html_tesm",
        helper_method: :render_html_tags
      )
    )
    component = described_class.new(field: presenter)
    render_inline(component)

    expect(page).to have_css("p", text: "Some content")
    expect(page).to have_css("h4", text: "Some heading")
  end
end
