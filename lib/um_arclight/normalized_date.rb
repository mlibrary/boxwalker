# frozen_string_literal: true

module UmArclight
  class NormalizedDate
    def initialize(inclusive, bulk, other)
      @inclusive = inclusive
      @bulk = bulk
      @other = other
    end

    def to_s
      date_fragments = []
      if !@inclusive.nil?
        date_fragments += @inclusive
      end
      if !@other.nil?
        date_fragments += @other
      end
      normalized_date = date_fragments.map(&:strip).join(", ")

      if !@bulk.nil?
        bulk_date_fragment = "(majority within " + @bulk.map(&:strip).join(", ") + ")"
        normalized_date = !normalized_date.empty? ? [ normalized_date, bulk_date_fragment ].join(" ") : bulk_date_fragment
      end
      normalized_date
    end
  end
end
