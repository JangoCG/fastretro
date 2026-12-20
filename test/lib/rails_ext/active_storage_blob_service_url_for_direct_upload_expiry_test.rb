require "test_helper"

class ActiveStorageBlobServiceUrlForDirectUploadExpiryTest < ActiveSupport::TestCase
  test "defaults direct upload URL expiry to 48 hours without changing service default" do
    assert_equal 48.hours, ActiveStorage.service_urls_for_direct_uploads_expire_in

    blob = ActiveStorage::Blob.new(key: "test-key", filename: "test.png", content_type: "image/png", byte_size: 10, checksum: "abc", service_name: "test")
    captured_expires_in = nil
    blob.service.stubs(:url_for_direct_upload).with do |_key, **kwargs|
      captured_expires_in = kwargs[:expires_in]
      true
    end.returns("https://example.test/upload")

    blob.service_url_for_direct_upload

    assert_equal 48.hours, captured_expires_in
  end
end
