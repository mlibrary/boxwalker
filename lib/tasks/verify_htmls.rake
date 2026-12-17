# frozen_string_literal: true

namespace :boxwalker do
  desc "Using verify_eads.json, verify that each eadid with a single source file has a " \
       "corresponding archived pdf/<slug>/<eadid>.html under FINDING_AID_DATA"
  task verify_htmls: :environment do
    verifier = FindingAid::ArchiveVerifier.new
    missing = verifier.missing_htmls

    if missing.empty?
      puts "All #{verifier.single_file_entries.size} eadid(s) with a single source file " \
           "have a corresponding archived HTML."
    else
      puts "#{missing.size} of #{verifier.single_file_entries.size} eadid(s) are missing their archived HTML:"
      missing.each do |eadid, files|
        slug = files.first.split("/", 2).first
        puts "  #{eadid} (source: #{files.first}) -- expected pdf/#{slug}/#{eadid}.html"
      end
      exit 1
    end
  end
end
