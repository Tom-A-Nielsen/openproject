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

require "spec_helper"

RSpec.describe "Filtering the work packages of the search page on a later page", :js,
               with_settings: { per_page_options: "1, 50" } do
  create_shared_association_defaults_for_work_package_factory

  let(:admin) { create(:admin) }
  let(:project) { create(:project) }
  let(:closed_status) { create(:closed_status) }

  let!(:open_match) { create(:work_package, project:, subject: "Login problems handbook") }
  let!(:other_open_match) { create(:work_package, project:, subject: "Login problems guide") }
  let!(:closed_match) { create(:work_package, project:, subject: "Login problems archive", status: closed_status) }
  let!(:other_closed_match) do
    create(:work_package, project:, subject: "Login problems postmortem", status: closed_status)
  end
  let!(:unrelated_closed) { create(:work_package, project:, subject: "Quarterly budget review", status: closed_status) }
  let!(:unrelated_open) { create(:work_package, project:, subject: "Quarterly planning") }

  let(:table) { Pages::EmbeddedWorkPackagesTable.new(find(".work-packages-embedded-view--container")) }
  let(:filters) { Components::WorkPackages::Filters.new }
  let(:pagination) { Components::TablePagination.new }

  before do
    login_as(admin)
    visit search_path(q: "login problems", filter: "work_packages", scope: "all")
    pagination.expect_range(1, 1, 4)
  end

  def open_advanced_filters
    page.find(".advanced-filters--toggle").click
  end

  it "keeps the search text when adding a filter" do
    pagination.go_to_page(2)
    pagination.expect_range(2, 2, 4)

    open_advanced_filters
    filters.add_filter_by("Status", "is (OR)", closed_status.name)

    pagination.expect_range(1, 1, 2)
    table.ensure_work_package_not_listed!(unrelated_closed)
  end

  it "keeps the search text when removing a filter" do
    open_advanced_filters
    filters.add_filter_by("Status", "is (OR)", open_match.status.name)
    pagination.expect_range(1, 1, 2)

    pagination.go_to_page(2)
    pagination.expect_range(2, 2, 2)

    filters.remove_filter("status")

    pagination.expect_range(1, 1, 4)
  end

  it "applies a changed search text" do
    pagination.go_to_page(2)
    pagination.expect_range(2, 2, 4)

    open_advanced_filters
    fill_in "filter-by-text-input", with: "quarterly"

    pagination.expect_range(1, 1, 2)
  end
end
