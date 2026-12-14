module UmArclight
  class NormalizedDate
    def initialize(inclusive, bulk, other)
      @inclusive = inclusive
      @bulk = bulk
      @other = other
    end

    def to_s
      normalized_date = ""
      if !@inclusive.nil?
        normalized_date += @inclusive.map { |d| d.strip }.join(", ")
      end
      if !@bulk.nil?
        normalized_date += " (majority within " + @bulk.map { |d| d.strip }.join(", ") + ")"
      end
      if !@other.nil?
        normalized_date += ", " + @other.map { |d| d.strip }.join(", ")
      end
      normalized_date
    end
  end
end
