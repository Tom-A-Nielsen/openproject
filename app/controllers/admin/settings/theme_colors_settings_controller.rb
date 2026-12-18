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

module Admin::Settings
  class ThemeColorsSettingsController < ::Admin::SettingsController
    menu_item :theme_colors

    def update
      return super if invalid_colors.empty?

      flash[:error] = t("settings.theme_colors.invalid_color",
                        fields: invalid_colors.map { |name| t("setting_#{name}") }.join(", "))
      redirect_to action: :show
    end

    def upload_logo
      error = ThemeLogo.store(params[:logo])

      if error
        flash[:error] = t("settings.theme_colors.logo_errors.#{error}",
                          max_size: ActiveSupport::NumberHelper.number_to_human_size(ThemeLogo::MAX_SIZE))
      else
        flash[:notice] = t(:notice_successful_update)
      end

      redirect_to action: :show
    end

    def remove_logo
      ThemeLogo.remove
      flash[:notice] = t(:notice_successful_update)
      redirect_to action: :show
    end

    protected

    def settings_params
      super.to_h.each_with_object({}) do |(name, value), result|
        result[name] = ThemeColors.setting_names.include?(name.to_sym) ? theme_color_value(name, value) : value
      end
    end

    private

    def theme_color_value(name, value)
      color = ThemeColors.normalize(value)
      color == ThemeColors.default_for(name) ? "" : color.to_s
    end

    def invalid_colors
      @invalid_colors ||= ThemeColors.setting_names.reject do |name|
        ThemeColors.valid?(params.dig(:settings, name))
      end
    end
  end
end
