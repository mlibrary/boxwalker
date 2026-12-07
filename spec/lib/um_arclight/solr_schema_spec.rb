# frozen_string_literal: true

require "rails_helper"
require "nokogiri"
require "traject"
require "traject/nokogiri_reader"

# Displayed fields must be keyword-searchable: either copied into the catch-all
# `text` field or listed in the search handler's qf.
RSpec.describe "Solr schema keyword searchability" do
  displayed_fields = %w[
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
  ]

  let(:schema) { Nokogiri::XML(File.read(Rails.root.join("solr/conf/schema.xml"))) }
  let(:solrconfig) { Nokogiri::XML(File.read(Rails.root.join("solr/conf/solrconfig.xml"))) }
  let(:copied_to_text) { schema.xpath("//copyField[@dest='text']").map { |n| n["source"] } }

  displayed_fields.each do |field|
    it "copies #{field} into text" do
      expect(copied_to_text).to include(field)
    end
  end

  %w[qf pf].each do |param|
    it "includes text in the default #{param}" do
      value = solrconfig.at_xpath("//str[@name='#{param}'][1]").text
      expect(value.split.map { |f| f.split("^").first }).to include("text")
    end
  end

  describe "traject output for the BHL fixture" do
    let(:indexed) do
      record = File.open(Rails.root.join("spec/fixtures/bhl/umich-bhl-032.xml"), "r:UTF-8:UTF-8") do |file|
        CompressedReader.new(file, {}).first
      end
      indexer = Traject::Indexer::NokogiriIndexer.new.tap do |i|
        i.settings do
          provide "repository", "bhl"
          provide "writer_class_name", "Traject::ArrayWriter"
        end
        i.load_config_file(Rails.root.join("lib/um_arclight/traject/ead2_config.rb"))
      end
      indexer.map_record(record)
    end

    # Fields the fixture has no source markup for are skipped.
    %w[authors_creators_tesim acqinfo_tesim descrules_ssm].each do |field|
      it "produces #{field}, so its copyField is not a no-op" do
        expect(indexed[field]).not_to be_empty
      end
    end
  end
end
