# frozen_string_literal: true

require 'rails_helper'

RSpec.describe FindingAid::ArchiveVerifier do
  let(:data_dir) { Dir.mktmpdir }
  let(:eads_json_path) { File.join(data_dir, 'verify_eads.json') }

  def write_eadid_map(map)
    File.write(eads_json_path, JSON.generate(map))
  end

  after do
    FileUtils.rm_rf(data_dir)
  end

  describe '#initialize' do
    it 'defaults data_dir to FINDING_AID_DATA' do
      original_finding_aid_data = ENV['FINDING_AID_DATA']
      ENV['FINDING_AID_DATA'] = data_dir

      begin
        expect(described_class.new.data_dir).to eq(data_dir)
      ensure
        ENV['FINDING_AID_DATA'] = original_finding_aid_data
      end
    end

    it 'accepts an explicit data_dir' do
      expect(described_class.new(data_dir: data_dir).data_dir).to eq(data_dir)
    end
  end

  describe '#eadid_map' do
    context 'when verify_eads.json does not exist' do
      it 'raises EadsJsonNotFound' do
        expect { described_class.new(data_dir: data_dir).eadid_map }
          .to raise_error(FindingAid::ArchiveVerifier::EadsJsonNotFound, /#{Regexp.escape(eads_json_path)}/)
      end
    end

    context 'when verify_eads.json exists' do
      before do
        write_eadid_map('umich-scl-waldman' => [ 'scrc/waldman.xml' ])
      end

      it 'parses the JSON file' do
        expect(described_class.new(data_dir: data_dir).eadid_map).to eq(
          'umich-scl-waldman' => [ 'scrc/waldman.xml' ]
        )
      end
    end
  end

  describe '#single_file_entries' do
    before do
      write_eadid_map(
        'umich-scl-single' => [ 'scrc/single.xml' ],
        'umich-scl-duplicate' => [ 'scrc/dup1.xml', 'scrc/dup2.xml' ]
      )
    end

    it 'only includes eadids backed by exactly one source file' do
      expect(described_class.new(data_dir: data_dir).single_file_entries).to eq(
        'umich-scl-single' => [ 'scrc/single.xml' ]
      )
    end
  end

  describe '#missing_xmls' do
    before do
      write_eadid_map(
        'umich-scl-has-xml' => [ 'scrc/has_xml.xml' ],
        'umich-scl-missing-xml' => [ 'scrc/missing_xml.xml' ],
        'umich-scl-duplicate' => [ 'scrc/dup1.xml', 'scrc/dup2.xml' ]
      )
      FileUtils.mkdir_p(File.join(data_dir, 'xml', 'scrc'))
      FileUtils.touch(File.join(data_dir, 'xml', 'scrc', 'umich-scl-has-xml.xml'))
    end

    it 'returns single-file eadids missing their archived xml/<slug>/<eadid>.xml' do
      expect(described_class.new(data_dir: data_dir).missing_xmls).to eq(
        'umich-scl-missing-xml' => [ 'scrc/missing_xml.xml' ]
      )
    end

    it 'excludes duplicate-key eadids even when no archive exists for them' do
      expect(described_class.new(data_dir: data_dir).missing_xmls).not_to have_key('umich-scl-duplicate')
    end
  end

  describe '#missing_pdfs' do
    before do
      write_eadid_map(
        'umich-scl-has-pdf' => [ 'scrc/has_pdf.xml' ],
        'umich-scl-missing-pdf' => [ 'scrc/missing_pdf.xml' ],
        'umich-scl-duplicate' => [ 'scrc/dup1.xml', 'scrc/dup2.xml' ]
      )
      FileUtils.mkdir_p(File.join(data_dir, 'pdf', 'scrc'))
      FileUtils.touch(File.join(data_dir, 'pdf', 'scrc', 'umich-scl-has-pdf.pdf'))
    end

    it 'returns single-file eadids missing their archived pdf/<slug>/<eadid>.pdf' do
      expect(described_class.new(data_dir: data_dir).missing_pdfs).to eq(
        'umich-scl-missing-pdf' => [ 'scrc/missing_pdf.xml' ]
      )
    end

    it 'excludes duplicate-key eadids even when no archive exists for them' do
      expect(described_class.new(data_dir: data_dir).missing_pdfs).not_to have_key('umich-scl-duplicate')
    end
  end

  describe '#missing_htmls' do
    before do
      write_eadid_map(
        'umich-scl-has-html' => [ 'scrc/has_html.xml' ],
        'umich-scl-missing-html' => [ 'scrc/missing_html.xml' ],
        'umich-scl-duplicate' => [ 'scrc/dup1.xml', 'scrc/dup2.xml' ]
      )
      FileUtils.mkdir_p(File.join(data_dir, 'pdf', 'scrc'))
      FileUtils.touch(File.join(data_dir, 'pdf', 'scrc', 'umich-scl-has-html.html'))
      FileUtils.touch(File.join(data_dir, 'pdf', 'scrc', 'umich-scl-missing-html.pdf'))
    end

    it 'returns single-file eadids missing their archived pdf/<slug>/<eadid>.html' do
      expect(described_class.new(data_dir: data_dir).missing_htmls).to eq(
        'umich-scl-missing-html' => [ 'scrc/missing_html.xml' ]
      )
    end

    it 'excludes duplicate-key eadids even when no archive exists for them' do
      expect(described_class.new(data_dir: data_dir).missing_htmls).not_to have_key('umich-scl-duplicate')
    end
  end

  context 'when no eadid is missing an archive' do
    before do
      write_eadid_map('umich-scl-complete' => [ 'scrc/complete.xml' ])
      FileUtils.mkdir_p(File.join(data_dir, 'xml', 'scrc'))
      FileUtils.mkdir_p(File.join(data_dir, 'pdf', 'scrc'))
      FileUtils.touch(File.join(data_dir, 'xml', 'scrc', 'umich-scl-complete.xml'))
      FileUtils.touch(File.join(data_dir, 'pdf', 'scrc', 'umich-scl-complete.pdf'))
      FileUtils.touch(File.join(data_dir, 'pdf', 'scrc', 'umich-scl-complete.html'))
    end

    it 'returns empty hashes for missing_xmls, missing_pdfs, and missing_htmls' do
      verifier = described_class.new(data_dir: data_dir)
      expect(verifier.missing_xmls).to eq({})
      expect(verifier.missing_pdfs).to eq({})
      expect(verifier.missing_htmls).to eq({})
    end
  end
end
