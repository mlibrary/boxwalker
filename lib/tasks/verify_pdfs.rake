# frozen_string_literal: true

require "json"

namespace :boxwalker do
  desc "Using verify_eads.json, verify that each eadid with a single source file has a " \
       "corresponding archived pdf/<slug>/<eadid>.pdf under FINDING_AID_DATA"
  task :verify_pdfs do
    data_dir = ENV.fetch("FINDING_AID_DATA", File.expand_path("../../data", __dir__))
    eads_json_path = File.join(data_dir, "verify_eads.json")

    unless File.exist?(eads_json_path)
      raise "#{eads_json_path} not found. Run `rake boxwalker:verify_eads` first."
    end

    eadid_map = JSON.parse(File.read(eads_json_path))

    # Only eadids backed by exactly one source file have an unambiguous archived
    # pdf/<slug>/<eadid>.pdf location to check; duplicate-key eadids are skipped.
    single_file_entries = eadid_map.select { |_eadid, files| files.size == 1 }

    missing = single_file_entries.reject do |eadid, files|
      slug = files.first.split("/", 2).first
      File.exist?(File.join(data_dir, "pdf", slug, "#{eadid}.pdf"))
    end

    if missing.empty?
      puts "All #{single_file_entries.size} eadid(s) with a single source file have a corresponding archived PDF."
    else
      puts "#{missing.size} of #{single_file_entries.size} eadid(s) are missing their archived PDF:"
      missing.each do |eadid, files|
        slug = files.first.split("/", 2).first
        puts "  #{eadid} (source: #{files.first}) -- expected pdf/#{slug}/#{eadid}.pdf"
      end
      exit 1
    end
  end
end
