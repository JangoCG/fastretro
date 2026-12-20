require "test_helper"
require "yabeda"
require "yabeda/solid_queue"

class Yabeda::SolidQueueTest < ActiveSupport::TestCase
  setup do
    skip "Metrics are only installed in SaaS mode" unless FastRetro.saas?
  end

  test "skips queue queries when not running as supervisor" do
    ::SolidQueue.stubs(:supervisor?).returns(false)
    ::SolidQueue::FailedExecution.expects(:count).never
    ::SolidQueue::ClaimedExecution.expects(:where).never
    ::SolidQueue::ScheduledExecution.expects(:where).never
    ::SolidQueue::RecurringTask.expects(:count).never

    solid_queue_collector.call
  end

  test "collects queue gauges when running as supervisor" do
    ::SolidQueue.stubs(:supervisor?).returns(true)
    ::SolidQueue::FailedExecution.expects(:count).returns(2)
    claimed_scope = mock
    claimed_scope.expects(:count).returns(1)
    ::SolidQueue::ClaimedExecution.expects(:where).with(process: nil).returns(claimed_scope)
    scheduled_scope = mock
    scheduled_scope.expects(:count).returns(3)
    ::SolidQueue::ScheduledExecution.expects(:where).returns(scheduled_scope)
    ::SolidQueue::RecurringTask.expects(:count).twice.returns(4, 1)

    solid_queue_collector.call

    assert_equal 2, Yabeda.solid_queue.jobs_failed_count.get({})
    assert_equal 1, Yabeda.solid_queue.jobs_unreleased_count.get({})
    assert_equal 3, Yabeda.solid_queue.jobs_scheduled_and_delayed_count.get({})
    assert_equal 4, Yabeda.solid_queue.recurring_tasks_count.get({})
    assert_equal 1, Yabeda.solid_queue.recurring_tasks_delayed_count.get({})
  end

  private
    def solid_queue_collector
      Yabeda.collectors.find { |collector| collector.source_location&.first&.end_with?("lib/yabeda/solid_queue.rb") }
    end
end
