require "test_helper"

class JobMemoryTest < ActiveSupport::TestCase
  class MemoryTestJob < ActiveJob::Base
    def perform
      "finished"
    end
  end

  setup do
    @previous_log_job_memory = ENV["LOG_JOB_MEMORY"]
  end

  teardown do
    ENV["LOG_JOB_MEMORY"] = @previous_log_job_memory
  end

  test "memory diagnostics are opt in" do
    ENV.delete("LOG_JOB_MEMORY")
    Memory::Stats.expects(:new).never

    assert_equal "finished", MemoryTestJob.perform_now
  end

  test "enabled diagnostics log memory and GC totals" do
    ENV["LOG_JOB_MEMORY"] = "true"
    job = MemoryTestJob.new
    output = StringIO.new
    logger = ActiveSupport::TaggedLogging.new(Logger.new(output))
    job.stubs(:logger).returns(logger)

    assert_equal "finished", job.perform_now

    entry = output.string.lines.find { |line| line.include?("[JobMemory] ") }
    assert entry, "expected a [JobMemory] log line"
    payload = JSON.parse(entry.split("[JobMemory] ", 2).last)
    assert_kind_of Integer, payload.dig("gc", "total", "major_gc_count")
    assert_kind_of Integer, payload.dig("memory", "total", "rss_bytes")
  end
end
