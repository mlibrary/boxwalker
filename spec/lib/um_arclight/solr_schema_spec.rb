# frozen_string_literal: true

require "rails_helper"
require "nokogiri"

# Displayed fields must be keyword-searchable: either copied into the catch-all
# `text` field or listed in the search handler's qf.
RSpec.describe "Solr schema keyword searchability" do
  let(:schema) { Nokogiri::XML(File.read(Rails.root.join("solr/conf/schema.xml"))) }
  let(:copied_to_text) { schema.xpath("//copyField[@dest='text']").map { |n| n["source"] } }

  %w[
    authors_creators_tesim
    acqinfo_tesim
    otherfindaid_tesim
    prefercite_tesim
    other_tesim
    dimensions_tesim
    physfacet_tesim
    extent_tesim
    formats_ssim
    creator_ssim
    descrules_ssm
  ].each do |field|
    it "copies #{field} into text" do
      expect(copied_to_text).to include(field)
    end
  end
end
