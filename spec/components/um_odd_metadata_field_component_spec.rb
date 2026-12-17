# frozen_string_literal: true

require "rails_helper"

RSpec.describe UmOddMetadataFieldComponent, type: :component do
  include ViewComponent::TestHelpers

  it "renders without a heading" do
    document = SolrDocument.new(
      "id" => "x",
      "odd_html_tesm" => "Some content"
    )
    presenter = Blacklight::FieldPresenter.new(
      vc_test_controller.view_context,
      document,
      Blacklight::Configuration::Field.new(
        display_label: "odd",
        key: "odd",
        field: "odd_html_tesm"
      )
    )
    component = described_class.new(field: presenter)
    result = render_inline(component)
    p result.to_html
  end

  it "renders with a heading" do
    document = SolrDocument.new(
      "id" => "x",
      "odd_html_tesm" => "Some content",
      "odd_heading_ssm" => ["Some heading"]
    )
    presenter = Blacklight::FieldPresenter.new(
      vc_test_controller.view_context,
      document,
      Blacklight::Configuration::Field.new(
        display_label: "odd",
        key: "odd",
        field: "odd_html_tesm"
      )
    )
    component = described_class.new(field: presenter)
    result = render_inline(component)
    p result.to_html

    expect(page).to have_css('h4', text: "Some heading")
  end
end
