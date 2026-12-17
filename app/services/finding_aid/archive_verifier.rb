# frozen_string_literal: true

require "json"

module FindingAid
  # Reads data/verify_eads.json (produced by `rake boxwalker:verify_eads`) and determines
  # which eadids -- among those backed by exactly one source file -- are missing their
  # archived xml/<slug>/<eadid>.xml, pdf/<slug>/<eadid>.pdf, or pdf/<slug>/<eadid>.html
  # under FINDING_AID_DATA.
  #
  # Duplicate-key eadids (more than one source file) are excluded since they have no
  # single unambiguous archive location to check.
  class ArchiveVerifier
    class EadsJsonNotFound < StandardError; end

    attr_reader :data_dir

    def initialize(data_dir: ENV.fetch("FINDING_AID_DATA", Rails.root.join("data").to_s))
      @data_dir = data_dir
    end

    def eadid_map
      @eadid_map ||= load_eadid_map
    end

    # eadid => [ "slug/filename.xml" ] entries with exactly one source file.
    def single_file_entries
      @single_file_entries ||= eadid_map.select { |_eadid, files| files.size == 1 }
    end

    # eadid => [ "slug/filename.xml" ] for single-file entries missing xml/<slug>/<eadid>.xml
    def missing_xmls
      missing_archives("xml", "xml")
    end

    # eadid => [ "slug/filename.xml" ] for single-file entries missing pdf/<slug>/<eadid>.pdf
    def missing_pdfs
      missing_archives("pdf", "pdf")
    end

    # eadid => [ "slug/filename.xml" ] for single-file entries missing pdf/<slug>/<eadid>.html
    def missing_htmls
      missing_archives("pdf", "html")
    end

    private

    def missing_archives(subdir, ext)
      single_file_entries.reject do |eadid, files|
        slug = files.first.split("/", 2).first
        File.exist?(File.join(data_dir, subdir, slug, "#{eadid}.#{ext}"))
      end
    end

    def load_eadid_map
      eads_json_path = File.join(data_dir, "verify_eads.json")

      unless File.exist?(eads_json_path)
        raise EadsJsonNotFound, "#{eads_json_path} not found. Run `rake boxwalker:verify_eads` first."
      end

      JSON.parse(File.read(eads_json_path))
    end
  end
end
