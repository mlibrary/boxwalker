# frozen_string_literal: true

require "rails_helper"

RSpec.describe UmArclight::NormalizedDate do
  it "handles only inclusive dates" do
    normalized_date = described_class.new([ "1990-2000", "2003-2010" ], nil, nil)
    expect(normalized_date.to_s).to eq("1990-2000, 2003-2010")
  end

  it "handles only bulk dates" do
    normalized_date = described_class.new(nil, [ "1990-2000", "2003-2005" ], nil)
    expect(normalized_date.to_s).to eq("(majority within 1990-2000, 2003-2005)")
  end

  it "handles only other dates" do
    normalized_date = described_class.new(nil, nil, [ "1990-2000" ])
    expect(normalized_date.to_s).to eq("1990-2000")
  end

  it "handles all dates" do
    normalized_date = described_class.new([ "1990-2000" ], [ "1994-1996" ], [ "2003-2010" ])
    expect(normalized_date.to_s).to eq("1990-2000, 2003-2010 (majority within 1994-1996)")
  end

  it "handles inclusive and bulk dates" do
    normalized_date = described_class.new([ "1990-2000" ], [ "1994-1996" ], nil)
    expect(normalized_date.to_s).to eq("1990-2000 (majority within 1994-1996)")
  end

  it "handles bulk and other dates" do
    normalized_date = described_class.new(nil, [ "1994-1996" ], [ "1990-2000" ])
    expect(normalized_date.to_s).to eq("1990-2000 (majority within 1994-1996)")
  end

  it "handles inclusive and other dates" do
    normalized_date = described_class.new([ "1994-1996" ], nil, [ "1990-2000" ])
    expect(normalized_date.to_s).to eq("1994-1996, 1990-2000")
  end

  it "handles no dates" do
    normalized_date = described_class.new(nil, nil, nil)
    expect(normalized_date.to_s).to eq("")
  end

  it "strips extra whitespace" do
    normalized_date = described_class.new([ "   1990-2000   " ], [ "  1994-1996   " ], nil)
    expect(normalized_date.to_s).to eq("1990-2000 (majority within 1994-1996)")
  end
end
