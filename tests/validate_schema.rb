# Required in CI. No network requests or package installation.
require "json"
require "json_schemer"

docs = ENV.fetch("REPORT_DOCS", File.expand_path("../docs", __dir__))
schema = JSON.parse(File.read("#{docs}/report.schema.json"))
abort "Invalid JSON Schema" unless JSONSchemer.valid_schema?(schema)
validator = JSONSchemer.schema(schema)
examples = %w[quick deep research compare].map { |mode| "#{docs}/examples/synthetic-#{mode}.json" }
def totals_match?(report)
  s = report.fetch("summary")
  rows = report.fetch("items")
  return false unless rows.map { |r| r["id"] } == (1..rows.size).to_a
  if report["mode"] == "compare"
    return false unless rows.size == s["changed_owners"]
    return true if report["view"] == "quick"
    return s["intel_after"] - s["intel_before"] == s["intel_delta"] &&
           s["intel_entered"] - s["intel_left"] == s["intel_delta"] &&
           rows.sum { |r| r["intel_delta"] } == s["intel_delta"] &&
           rows.all? do |r|
             r["intel_after"] - r["intel_before"] == r["intel_delta"] &&
               r["components"].sum { |c| c["intel_delta"] } == r["intel_delta"]
           end
  end
  return false unless s["intel_mains"] == s["intel"] + s["i386"]
  return false unless s.values_at(*%w[arm64 universal intel_mains scripts unresolved]).sum == s["applications"]
  case report["mode"]
  when "deep"
    s["intel_components"] == s["embedded"] + s["standalone"] &&
      s["intel_components"] == s.values_at(*%w[high medium low]).sum &&
      rows.all? { |r| r["intel_components"] == r.values_at(*%w[high medium low]).sum }
  when "research"
    s["leads"] == s.values_at(*%w[same_product alternatives built_in web]).sum &&
      s["leads"] + s["unverified"] == s["intel_mains"] &&
      s.values_at(*%w[high medium low none]).sum == s["intel_mains"] &&
      s.values_at(*%w[core partial unknown_fit]).sum == s["intel_mains"]
  else
    true
  end
end

(examples + ARGV).each do |path|
  report = JSON.parse(File.read(path))
  error = validator.validate(report).first
  abort "Schema violation in #{File.basename(path)} at #{error['data_pointer']}" if error
  abort "Inconsistent totals in #{File.basename(path)}" unless totals_match?(report)
  next unless examples.include?(path)
  abort "Example version differs from CLI" unless report["version"] == ENV.fetch("REPORT_VERSION", report["version"])
  md = File.read(path.sub(/\.json$/, ".md"))
  abort "Example modes differ" unless path.end_with?("synthetic-#{report['mode']}.json")
  abort "Example metadata differs" unless md.include?(report["generated_at"]) && md.include?(report["version"])
  abort "Missing Markdown summary" unless md.include?("## Summary")
  counts = md.scan(/^\| [^|]+ \| (-?\d+) \|$/).flatten.map(&:to_i)
  abort "Markdown totals differ" unless counts.sort == report["summary"].values.sort
end

report = JSON.parse(File.read(examples.last))
research = JSON.parse(File.read(examples[2]))
owner = report["items"].first
lead = research["items"].first
event = owner["components"].first
invalid = [
  report.merge("schema_version" => 2),
  report.merge("generated_at" => "yesterday"),
  report.merge("items" => [owner.merge("status" => "added")]),
  report.merge("items" => [owner.merge("components" => [event.merge("status" => "missing")])]),
  report.merge("items" => [owner.merge("components" => [event.merge("status" => "added")])]),
  report.merge("items" => [owner.reject { |k,_| k == "previous_name" }]),
  research.merge("view" => "summary"),
  research.merge("items" => [lead.merge("confidence" => "low")]),
  research.merge("items" => [lead.merge("architecture" => "unknown")]),
  research.merge("items" => [lead.reject { |k,_| k == "reviewed" }]),
  research.merge("items" => [lead.merge("source" => "http://example.org")]),
  report.merge("include_names" => false),
  report.merge("view" => "quick"),
  report.merge("summary" => report.fetch("summary").merge("apps_added" => -1)),
  report.merge("items" => [report.fetch("items").first.merge("path" => "/Example")])
]
invalid.each_with_index { |bad, i| abort "Invalid report #{i} accepted" if validator.valid?(bad) }
abort "Broken delta accepted" if totals_match?(report.merge("summary" => report["summary"].merge("intel_delta" => 0)))
puts "Schema PASS (#{examples.size} examples, #{ARGV.size} generated reports, #{invalid.size} negative cases)"
