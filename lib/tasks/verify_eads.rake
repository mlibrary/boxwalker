# frozen_string_literal: true

require "json"

namespace :boxwalker do
  desc "Build a map of normalized eadid => [slug/filename, ...] for files under FINDING_AID_DATA/ead, " \
       "writing the full map to data/verify_eads.json, and printing eadids shared by more than one " \
       "file or that match a REDIRECT_MAP source id"
  task verify_eads: :environment do
    require Rails.root.join("config", "redirect_map").to_s

    data_dir = ENV.fetch("FINDING_AID_DATA", Rails.root.join("data").to_s)
    ead_root = File.join(data_dir, "ead")
    output_path = File.join(data_dir, "verify_eads.json")

    eadid_map = Hash.new { |hash, key| hash[key] = [] }

    Dir.glob(File.join(ead_root, "*", "*.xml")).sort.each do |xml_path|
      slug = File.basename(File.dirname(xml_path))
      filename = File.basename(xml_path)
      relative_path = "#{slug}/#{filename}"

      begin
        # Some EAD files declare a default namespace (e.g. "urn:isbn:1-931666-22-9"),
        # which would otherwise prevent the unprefixed //eadid xpath from matching.
        doc = Nokogiri::XML(File.read(xml_path))
        doc.remove_namespaces!
        raw_eadid = doc.at_xpath("//eadid")&.text
        eadid = UmArclight::NormalizedId.new(raw_eadid).to_s

        eadid_map[eadid] << relative_path
      rescue => e
        warn "Skipping #{relative_path}: #{e.message}"
      end
    end

    File.write(output_path, JSON.pretty_generate(eadid_map))
    puts "Wrote #{eadid_map.size} eadid(s) to #{output_path}"

    duplicates = eadid_map.select { |_eadid, files| files.size > 1 }

    if duplicates.empty?
      puts "No eadid is shared by more than one file."
    else
      puts "#{duplicates.size} eadid(s) are shared by more than one file:"
      duplicates.each do |eadid, files|
        puts "  #{eadid}: #{files.join(', ')}"
      end
    end

    redirected = eadid_map.select { |eadid, _files| REDIRECT_MAP.key?(eadid) }

    if redirected.empty?
      puts "No file is using a redirected eadid."
    else
      puts "#{redirected.size} eadid(s) are redirected (REDIRECT_MAP source -> target) and should be updated:"
      redirected.each do |eadid, files|
        puts "  #{eadid} -> #{REDIRECT_MAP.fetch(eadid)}: #{files.join(', ')}"
      end
    end
  end
end
