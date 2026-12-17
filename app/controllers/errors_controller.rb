# frozen_string_literal: true

# Error pages rendered in the site layout (ported from umich-arclight).
class ErrorsController < ApplicationController
  def not_found
    respond_to do |format|
      format.html { render status: :not_found }
      format.any { head :not_found }
    end
  end

  private

  # Blacklight's non-catalog default drops :action, which would point the
  # header search autocomplete at /catalog instead of /catalog/suggest.
  def search_action_url(options = {})
    url_for(options.to_h.reverse_merge(controller: "catalog", action: "index"))
  end
end
