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

module ThemeLogo
  module_function

  MAX_SIZE = 1.megabyte

  CONTENT_TYPES = {
    "png" => "image/png",
    "jpg" => "image/jpeg",
    "gif" => "image/gif",
    "webp" => "image/webp"
  }.freeze

  FILENAME_FORMAT = /\Alogo-\h{16}\.(png|jpg|gif|webp)\z/

  # Stores an uploaded image and makes it the current logo.
  # Returns nil on success, or an error key.
  def store(upload)
    return :missing unless upload.respond_to?(:read) && upload.respond_to?(:size)
    return :too_large if upload.size > MAX_SIZE

    bytes = upload.read.b
    extension = detect_extension(bytes)
    return :invalid_type unless extension

    filename = write_file(bytes, extension)
    previous = current_filename
    Setting.theme_logo_file = filename
    delete_file(previous) if previous && previous != filename
    nil
  end

  def remove
    previous = current_filename
    Setting.theme_logo_file = ""
    delete_file(previous) if previous
  end

  def present?
    path.present?
  end

  def current_filename
    filename = Setting.theme_logo_file.to_s
    filename if FILENAME_FORMAT.match?(filename)
  end

  def path
    filename = current_filename
    return unless filename

    file = directory.join(filename)
    file if file.file?
  end

  def content_type
    filename = current_filename
    CONTENT_TYPES[File.extname(filename).delete_prefix(".")] if filename
  end

  def directory
    OpenProject::Configuration.attachments_storage_path.join("theme")
  end

  # Detects the image format from its magic bytes instead of trusting
  # the file name or the browser supplied content type.
  def detect_extension(bytes)
    if bytes.start_with?("\x89PNG\r\n\x1A\n".b)
      "png"
    elsif bytes.start_with?("\xFF\xD8\xFF".b)
      "jpg"
    elsif bytes.start_with?("GIF87a".b, "GIF89a".b)
      "gif"
    elsif bytes.byteslice(0, 4) == "RIFF".b && bytes.byteslice(8, 4) == "WEBP".b
      "webp"
    end
  end

  def write_file(bytes, extension)
    filename = "logo-#{Digest::SHA256.hexdigest(bytes)[0, 16]}.#{extension}"
    directory.mkpath
    File.binwrite(directory.join(filename), bytes)
    filename
  end

  def delete_file(filename)
    return unless FILENAME_FORMAT.match?(filename)

    FileUtils.rm_f(directory.join(filename))
  end
end
