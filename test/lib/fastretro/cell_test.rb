require "test_helper"

class FastRetro::CellTest < ActiveSupport::TestCase
  test "uses the configured cell root" do
    ENV.stubs(:[]).with("HOTCELL_ROOT").returns("/run/hotcell")

    assert_equal "/run/hotcell", FastRetro::Cell.root
  end

  test "self hosted production can process images without a cell" do
    Rails.stubs(:env).returns(ActiveSupport::EnvironmentInquirer.new("production"))
    ENV.stubs(:[]).with("HOTCELL_ROOT").returns(nil)

    assert_empty FastRetro::Cell.active_storage_configuration
  end

  test "the application and cell use the same protocol version" do
    cell = Bundler::LockfileParser.new(Rails.root.join("hotcell/Gemfile.lock").read)
    app = Bundler::LockfileParser.new(Rails.root.join("Gemfile.lock").read)

    assert_equal app.specs.find { |spec| spec.name == "hotcell-core" }.version,
      cell.specs.find { |spec| spec.name == "hotcell-core" }.version
  end
end
