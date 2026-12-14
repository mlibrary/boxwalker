# frozen_string_literal: true

namespace :boxwalker do
  desc "Using verify_eads.json, verify that each eadid with a single source file has a " \
       "corresponding archived xml/<slug>/<eadid>.xml under FINDING_AID_DATA"
  task verify_xmls: :environment do
    verifier = FindingAid::ArchiveVerifier.new
    missing = verifier.missing_xmls

    if missing.empty?
      puts "All #{verifier.single_file_entries.size} eadid(s) with a single source file " \
           "have a corresponding archived XML."
    else
      puts "#{missing.size} of #{verifier.single_file_entries.size} eadid(s) are missing their archived XML:"
      missing.each do |eadid, files|
        slug = files.first.split("/", 2).first
        puts "  #{eadid} (source: #{files.first}) -- expected xml/#{slug}/#{eadid}.xml"
      end
      exit 1
    end
  end
end
