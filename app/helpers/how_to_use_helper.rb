# frozen_string_literal: true

module HowToUseHelper
  LINK_DEFAULT = "https://guides.lib.umich.edu/usingfindingaids/"

  def how_to_use_link
    Rails.configuration.settings[:how_to_use_link].presence || LINK_DEFAULT
  end
end
