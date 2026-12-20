require "test_helper"
require "base64"

class ActionTextContentUnrecognizedAttachmentsTest < ActiveSupport::TestCase
  setup do
    @blobs = []
  end

  teardown do
    @blobs.each(&:purge)
  end

  test "keeps attachments without recognized attributes" do
    assert_kind_of ActionText::Attachables::MissingAttachable, content.attachments.sole.attachable
  end

  test "renders attachments without recognized attributes" do
    assert_match "<p>Hello</p><action-text-attachment>☒</action-text-attachment>", content.to_rendered_html_with_layout
  end

  test "locates attachables in one query, in order" do
    one, other = [ "one.png", "other.png" ].map { create_blob(it) }
    rich_content = ActionText::Content.new([ one, other, one ].map { ActionText::Attachment.from_attachable(it).to_html }.join)

    attachables = assert_queries_match(/FROM [`"]active_storage_blobs[`"]/, count: 1) { rich_content.attachments.map(&:attachable) }

    assert_equal [ one, other, one ], attachables
  end

  test "locates a deleted attachable and an attachment without recognized attributes as missing attachables" do
    blob = create_blob("deleted.png")
    html = ActionText::Attachment.from_attachable(blob).to_html + %(<action-text-attachment gid="gid://fastretro/Feedback/abc"></action-text-attachment>)
    blob.destroy
    @blobs.delete(blob)

    attachables = ActionText::Content.new(html).attachments.map(&:attachable)

    assert_equal [ ActionText::Attachables::MissingAttachable ] * 2, attachables.map(&:class)
  end

  test "the upstream implementation this patch replaces still needs replacing" do
    upstream = ActionText::Content.instance_method(:attachment_for_node).super_method

    assert_equal ActionText::Content, upstream&.owner,
      "Rails no longer defines Content#attachment_for_node itself"

    assert_nil upstream.bind(content).call(content.send(:attachment_nodes).sole),
      "Rails keeps attachments without recognized attributes now, so delete " \
        "lib/rails_ext/action_text_content_unrecognized_attachments.rb and this test"
  end

  private
    def content
      ActionText::Content.new(%(<p>Hello</p><action-text-attachment gid="gid://fastretro/Feedback/abc"></action-text-attachment>))
    end

    def create_blob(filename)
      bytes = Base64.decode64("iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=")
      blob = ActiveStorage::Blob.create_and_upload!(io: StringIO.new(bytes), filename: filename, content_type: "image/png", identify: false)
      @blobs << blob
      blob
    end
end
