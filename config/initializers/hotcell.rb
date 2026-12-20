require_relative "../../lib/fastretro/hotcell_pdf_previewer"
require_relative "../../lib/fastretro/unprocessable_attachments"

Rails.application.config.to_prepare { FastRetro::UnprocessableAttachments.install! }
