# frozen_string_literal: true

namespace :boxwalker do
  desc "Using verify_eads.json, verify that each eadid with a single source file has a " \
       "corresponding archived pdf/<slug>/<eadid>.pdf under FINDING_AID_DATA"
  task verify_pdfs: :environment do
    verifier = FindingAid::ArchiveVerifier.new
    missing = verifier.missing_pdfs

    if missing.empty?
      puts "All #{verifier.single_file_entries.size} eadid(s) with a single source file " \
           "have a corresponding archived PDF."
    else
      puts "#{missing.size} of #{verifier.single_file_entries.size} eadid(s) are missing their archived PDF:"
      missing.each do |eadid, files|
        slug = files.first.split("/", 2).first
        puts "  #{eadid} (source: #{files.first}) -- expected pdf/#{slug}/#{eadid}.pdf"
      end
      exit 1
    end
  end
end
