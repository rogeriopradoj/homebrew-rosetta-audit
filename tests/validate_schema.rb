# Required in CI. No network requests or package installation.
require "json"
require "json_schemer"

docs = ENV.fetch("REPORT_DOCS", File.expand_path("../docs", __dir__))
schema = JSON.parse(File.read("#{docs}/report.schema.json"))
abort "Invalid JSON Schema" unless JSONSchemer.valid_schema?(schema)
validator = JSONSchemer.schema(schema)
runtime_schema = JSON.parse(File.read("#{docs}/runtime.schema.json"))
abort "Invalid runtime schema" unless JSONSchemer.valid_schema?(runtime_schema)
runtime = JSONSchemer.schema(runtime_schema)
examples = %w[quick deep research compare running correlate].map { |mode| "#{docs}/examples/synthetic-#{mode}.json" }
def totals_match?(report)
  s = report.fetch("summary")
  rows = report.fetch("items")
  return false unless rows.map { |r| r["id"] } == (1..rows.size).to_a
  if report["schema_version"] == 2
    return false unless s["sightings"] == s["distinct_instances"] + s["repeat_sightings"]
    return false unless s["positive_samples"] <= s["usable_samples"] && s["usable_samples"] <= s["samples"]
    return false unless (s["samples"] == 1) == s["interval_seconds"].zero?
    return false unless s["positive_samples"] <= s["sightings"] && s["sightings"] <= s["process_rows"]
    return false unless s["peak_translated"] <= s["distinct_instances"]
    return false unless s["sightings"] <= s["positive_samples"] * s["peak_translated"]
    incomplete = s["usable_samples"] < s["samples"] ||
      %w[unreadable_rows inventory_partial unavailable unknown_role unresolved review].any? { |key| s.fetch(key, 0) > 0 }
    return false unless report["partial"] == incomplete
    return true if report["view"] == "flags"
    return false unless s["bundle_rows"] <= s["absolute_paths"] && s["absolute_paths"] <= s["process_rows"]
    roles = %w[main helper outside unavailable]
    if report["mode"] == "running"
      roles << "unknown_role"
    else
      roles += %w[unresolved outside_inventory]
      return false unless s["main"] + s["helper"] == s.values_at("disk_intel", "disk_universal", "review").sum
    end
    return false unless s["distinct_instances"] == s.values_at(*roles).sum
    return true if report["view"] == "summary"
    return false if s["app_groups"] && rows.size != s["app_groups"]
    return %w[main helper unresolved].all? do |key|
      rows.sum { |r| r[key] } == s.fetch(key) { s["unknown_role"] }
    end
  end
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

runtime_reports = []
(examples + ARGV).each do |path|
  report = JSON.parse(File.read(path))
  v2 = report["schema_version"] == 2
  error = (v2 ? runtime : validator).validate(report).first
  abort "Schema violation in #{File.basename(path)} at #{error['data_pointer']}" if error
  abort "Inconsistent totals in #{File.basename(path)}" unless totals_match?(report)
  if v2
    runtime_reports << report unless examples.include?(path)
    abort "v1 accepted runtime" if validator.valid?(report)
  end
  next unless v2 || examples.include?(path)
  abort "Example version differs from CLI" unless report["version"] == ENV.fetch("REPORT_VERSION", report["version"])
  md = File.read(path.sub(/\.json$/, ".md"))
  if examples.include?(path)
    abort "Example modes differ" unless path.end_with?("synthetic-#{report['mode']}.json")
    if v2
      fixture = report["mode"] == "running" ? "runtime-partial.json" : "runtime-correlation.json"
      generated = ARGV.find { |f| File.basename(f) == fixture }
      if generated
        fresh = JSON.parse(File.read(generated))
        stamp = fresh.fetch("generated_at")
        fresh["generated_at"] = report["generated_at"]
        abort "Stale #{fixture}" unless fresh == report
        actual_md = File.read(generated.sub(/\.json$/, ".md")).sub(stamp, report["generated_at"])
        abort "Stale Markdown for #{fixture}" unless md == actual_md
      end
    end
  end
  abort "Example metadata differs" unless md.include?(report["generated_at"]) && md.include?(report["version"])
  abort "Missing Markdown summary" unless md.include?("## Summary")
  abort "Partial marker mismatch" if v2 && md.include?("Partial coverage") != report["partial"]
  counts = md.scan(/^\| [^|]+ \| (-?\d+) \|$/).flatten.map(&:to_i)
  abort "Markdown totals differ" unless counts.sort == report["summary"].values.sort
end

unless runtime_reports.empty?
  named = runtime_reports.find { |r| r["include_names"] }
  abort "Missing runtime fixtures" unless named && runtime_reports.size >= 6
  item = named["items"].fetch(0)
  [
    named.merge("schema_version" => 1), named.merge("include_names" => false),
    named.merge("view" => "summary"), named.merge("mode" => "running"),
    named.merge("items" => [item.merge("pid" => 42)]),
    named.merge("items" => [item.merge("name" => "/private/Test.app")]),
    named.merge("summary" => named["summary"].merge("samples" => 0))
  ].each { |bad| abort "Invalid runtime record accepted" if runtime.valid?(bad) }
  puts "Runtime schema PASS (#{runtime_reports.size} reports, 7 negative cases)"
end

report = JSON.parse(File.read(examples[3]))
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
