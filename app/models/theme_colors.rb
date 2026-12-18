# frozen_string_literal: true

#-- copyright
# OpenProject is an open source project management software.
# Copyright (C) the OpenProject GmbH
#
# This program is free software; you can redistribute it and/or
# modify it under the terms of the GNU General Public License version 3.
#
# OpenProject is a fork of ChiliProject, which is a fork of Redmine. The copyright follows:
# Copyright (C) 2006-2013 Jean-Philippe Lang
# Copyright (C) 2010-2013 the ChiliProject Team
#
# This program is free software; you can redistribute it and/or
# modify it under the terms of the GNU General Public License
# as published by the Free Software Foundation; either version 2
# of the License, or (at your option) any later version.
#
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
#
# You should have received a copy of the GNU General Public License
# along with this program. If not, see <https://www.gnu.org/licenses/>.
#
# See COPYRIGHT and LICENSE files for more details.
#++

module ThemeColors
  module_function

  HEX_FORMAT = /\A#\h{6}\z/

  VARIABLES = {
    theme_header_bg_color: "header-bg-color",
    theme_main_menu_bg_color: "main-menu-bg-color",
    theme_main_menu_selected_color: "main-menu-bg-selected-background",
    theme_accent_color: "accent-color",
    theme_primary_button_color: "primary-button-color"
  }.freeze

  def setting_names
    VARIABLES.keys
  end

  def default_for(name)
    themes = OpenProject::CustomStyles::ColorThemes

    {
      theme_header_bg_color: themes::DEFAULT_HEADER_BG_COLOR,
      theme_main_menu_bg_color: themes::DEFAULT_MAIN_MENU_BG_COLOR,
      theme_main_menu_selected_color: themes::DEFAULT_HEADER_BG_COLOR,
      theme_accent_color: themes::ACCENT_COLOR,
      theme_primary_button_color: themes::PRIMER_PRIMARY_BUTTON_COLOR
    }.fetch(name.to_sym)
  end

  def valid?(value)
    value.blank? || HEX_FORMAT.match?(value.to_s.strip)
  end

  def normalize(value)
    value.to_s.strip.upcase.presence
  end

  def configured(name)
    value = Setting.public_send(name).to_s.strip
    value.upcase if HEX_FORMAT.match?(value)
  end

  def value_or_default(name)
    configured(name) || default_for(name)
  end

  def any_configured?
    setting_names.any? { |name| configured(name) }
  end

  # CSS custom properties for every configured color, including the derived
  # shades the enterprise design page would generate for the same color.
  def css_variables
    setting_names.each_with_object({}) do |name, vars|
      hex = configured(name)
      next unless hex

      vars[VARIABLES[name]] = hex
      vars.merge!(derived_variables(name, DesignColor.new(variable: VARIABLES[name], hexcode: hex)))
    end
  end

  def derived_variables(name, color)
    case name
    when :theme_header_bg_color
      header_variables(color)
    when :theme_main_menu_bg_color
      main_menu_variables(color)
    when :theme_accent_color
      accent_variables(color)
    when :theme_primary_button_color
      primary_button_variables(color)
    else
      {}
    end
  end

  def header_variables(color)
    vars = {
      "header-item-font-color" => color.contrasting_font_color,
      "header-item-font-hover-color" => color.contrasting_font_color,
      "header-border-bottom-color" => color.darken(0.1)
    }
    if color.bright?
      vars["header-border-bottom-width"] = "1px"
      vars["header-border-bottom-color"] = "#D0D7DE"
    end
    vars
  end

  def main_menu_variables(color)
    {
      "main-menu-font-color" => color.contrasting_font_color,
      "main-menu-border-width" => color.dark? ? "0px" : "1px"
    }
  end

  def accent_variables(color)
    {
      "accent-color--major1" => color.darken(0.2),
      "accent-color--major2" => color.darken(0.4),
      "accent-color--minor1" => color.lighten(0.8),
      "accent-color--minor2" => color.lighten(0.6),
      "accent-color--dark-mode" => color.lighten(0.4)
    }
  end

  def primary_button_variables(color)
    vars = {
      "primary-button-color--major1" => color.darken(0.18),
      "primary-button-color--minor1" => color.lighten(0.8),
      "primary-button-color--minor2" => color.lighten(0.6),
      "primary-button-color--dark-mode" => color.lighten(0.4),
      "font-color-on-primary" => color.contrasting_font_color
    }
    vars["button--primary-border-color"] = "#D0D7DE" if color.bright?
    vars
  end
end
