# Enable autotuner. Alternatively, call Autotuner.sample_ratio= with a value
# between 0 and 1.0 to sample on a portion of instances.
Autotuner.enabled = true

Autotuner.reporter = proc do |heuristic_report|
  Rails.logger.info "GCAUTOTUNE: #{heuristic_report}"
end
