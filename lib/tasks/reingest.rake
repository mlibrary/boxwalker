# frozen_string_literal: true

namespace :boxwalker do
  desc "Regenerate verify_eads.json, then reingest (via arclight:ingest_file) any eadid backed by " \
       "a single source file that is missing its archived XML or PDF. Each qualifying eadid is " \
       "reingested at most once, even if it is missing both archives."
  task reingest: :environment do
    Rake::Task["boxwalker:verify_eads"].invoke

    verifier = FindingAid::ArchiveVerifier.new
    to_reingest = verifier.missing_xmls.merge(verifier.missing_pdfs)

    if to_reingest.empty?
      puts "No eadid is missing its archived XML or PDF."
    else
      puts "Reingesting #{to_reingest.size} eadid(s) missing an archived XML or PDF..."
      failures = []

      to_reingest.each do |eadid, files|
        repo_id, file_name = files.first.split("/", 2)
        puts "  #{eadid}: queuing arclight:ingest_file[#{repo_id},#{file_name}]"

        begin
          Rake::Task["arclight:ingest_file"].reenable
          Rake::Task["arclight:ingest_file"].invoke(repo_id, file_name)
        rescue => e
          warn "  #{eadid}: failed to queue -- #{e.message}"
          failures << eadid
        end
      end

      if failures.any?
        puts "#{failures.size} of #{to_reingest.size} eadid(s) failed to queue: #{failures.join(', ')}"
        exit 1
      end
    end
  end
end
