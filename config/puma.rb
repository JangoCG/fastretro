# This configuration file will be evaluated by Puma. The top-level methods that
# are invoked here are part of Puma's configuration DSL. For more information
# about methods provided by the DSL, see https://puma.io/puma/Puma/DSL.html.
#
# Puma starts a configurable number of processes (workers) and each process
# serves each request in a thread from an internal thread pool.
#
# You can control the number of workers using ENV["WEB_CONCURRENCY"]. You
# should only set this value when you want to run 2 or more workers. The
# default is already 1. You can set it to `auto` to automatically start a worker
# for each available processor.
#
# The ideal number of threads per worker depends both on how much time the
# application spends waiting for IO operations and on how much you wish to
# prioritize throughput over latency.
#
# As a rule of thumb, increasing the number of threads will increase how much
# traffic a given process can handle (throughput), but due to CRuby's
# Global VM Lock (GVL) it has diminishing returns and will degrade the
# response time (latency) of the application.
#
# The default is set to 3 threads as it's deemed a decent compromise between
# throughput and latency for the average Rails application.
#
# Any libraries that use a connection pool or another resource pool should
# be configured to provide at least as many connections as the number of
# threads. This includes Active Record's `pool` parameter in `database.yml`.
# Specifies the `port` that Puma will listen on to receive requests; default is 3000.
port ENV.fetch("PORT", 3000)

# Specifies the `pidfile` that Puma will use.
pidfile ENV.fetch("PIDFILE", "tmp/pids/server.pid")

# Allow puma to be restarted by `bin/rails restart` command.
plugin :tmp_restart

# Only production configures a queue database, so a local supervisor dies on the missing
# solid_queue_recurring_tasks and takes Puma down with it.
unless FastRetro.saas? || Rails.env.local? || ENV["SOLID_QUEUE_IN_PUMA"] == "false"
  plugin :solid_queue
end

# Expose Prometheus metrics (SaaS only).
# In dev, overridden to http://127.0.0.1:9306/metrics in .mise.toml.
if FastRetro.saas?
  control_uri = Rails.env.local? ? "unix://tmp/pumactl.sock" : "auto"
  activate_control_app control_uri, no_token: true
  plugin :yabeda
  plugin :yabeda_prometheus
end

if Rails.env.local?
  threads_count = ENV.fetch("RAILS_MAX_THREADS", 3)
  threads threads_count, threads_count
else
  # Because we expect fewer I/O waits than Rails apps that connect to the
  # database over the network, start with a baseline config of 1 worker per CPU,
  # 1 thread per worker and tune it from there.
  workers Integer(ENV.fetch("WEB_CONCURRENCY") { Concurrent.physical_processor_count })
  threads 1, 1

  # Tidy the heap before forking workers for better copy-on-write efficiency.
  before_fork do
    Process.warmup
  end

  # Opportunistically run major GC between requests when the VM signals
  # it's needed, preferring idle time over mid-request.
  out_of_band do
    GC.start if GC.latest_gc_info(:need_major_by)
  end
end
