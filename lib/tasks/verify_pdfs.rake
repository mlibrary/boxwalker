namespace :boxwalker do
  desc "List xml/<slug>/<filename>.xml files under FINDING_AID_DATA that lack a pdf/<slug>/<filename>.pdf"
  task :verify_pdfs do
    data_dir = ENV.fetch("FINDING_AID_DATA", File.expand_path("../../data", __dir__))
    xml_root = File.join(data_dir, "xml")

    xml_files = Dir.glob(File.join(xml_root, "*", "*.xml")).sort
    missing = xml_files.reject do |xml|
      slug = File.basename(File.dirname(xml))
      File.exist?(File.join(data_dir, "pdf", slug, "#{File.basename(xml, '.xml')}.pdf"))
    end

    if missing.empty?
      puts "All #{xml_files.size} XML file(s) have a corresponding PDF."
    else
      puts "#{missing.size} of #{xml_files.size} XML file(s) are missing a PDF:"
      missing.each { |xml| puts xml.delete_prefix("#{data_dir}/") }
      exit 1
    end
  end
end
