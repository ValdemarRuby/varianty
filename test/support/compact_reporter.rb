require "minitest"

# Compact test output:
#   green - name of each passed test
#   red   - name, error and test file:line
class CompactReporter < Minitest::StatisticsReporter
  GREEN  = 32
  RED    = 31
  YELLOW = 33

  def record(result)
    super
    name = "#{result.klass}: #{result.name.delete_prefix("test_").tr("_", " ")}"

    if result.passed?
      io.puts paint(GREEN, "✓ #{name}")
    elsif result.skipped?
      io.puts paint(YELLOW, "- #{name}")
    else
      io.puts paint(RED, "✗ #{name}")
      io.puts paint(RED, error_text(result.failure).gsub(/^/, "    "))
      io.puts paint(RED, "    #{test_location(result)}")
    end
  end

  def report
    super
    failed = failures + errors
    passed = count - failed - skips
    line = "#{passed} пройшло, #{failed} впало"
    line += ", #{skips} пропущено" if skips.positive?
    io.puts
    io.puts paint(failed.zero? ? GREEN : RED, line)
  end

  private

  def error_text(failure)
    return failure.message.strip unless failure.is_a?(Minitest::UnexpectedError)

    "#{failure.error.class}: #{failure.error.message.lines.first.to_s.strip}"
  end

  # The line inside the test's own file, not in the app or in a gem.
  def test_location(result)
    file, line = result.source_location
    trace = result.failure.is_a?(Minitest::UnexpectedError) ? result.failure.error.backtrace : result.failure.backtrace
    hit = Array(trace).find { |l| l.start_with?("#{file}:") || File.expand_path(l[/\A[^:]+/].to_s) == File.expand_path(file) }
    line = hit[/:(\d+)/, 1] if hit
    "#{File.expand_path(file).delete_prefix("#{Dir.pwd}/")}:#{line}"
  end

  def paint(code, text)
    "\e[#{code}m#{text}\e[0m"
  end
end

module Minitest
  # Replaces the default reporters (Rails' and Minitest's own).
  def self.plugin_compact_init(options)
    reporter.reporters.clear
    reporter << CompactReporter.new(options[:io], options)
  end
end
Minitest.extensions << "compact" unless Minitest.extensions.include?("compact")
