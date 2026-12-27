# Optional developer check using an already available JSONSchemer installation.
require "json"
require "json_schemer"

root = File.expand_path("..", __dir__)
schema = JSON.parse(File.read("#{root}/docs/report.schema.json"))
abort "Invalid JSON Schema" unless JSONSchemer.valid_schema?(schema)
validator = JSONSchemer.schema(schema)
examples = Dir["#{root}/docs/examples/synthetic-*.json"]
abort "Missing synthetic examples" unless examples.size == 4
(examples + ARGV).each do |path|
  report = JSON.parse(File.read(path))
  abort "Report violates schema: #{File.basename(path)}" unless validator.valid?(report)
end

report = JSON.parse(File.read("#{root}/docs/examples/synthetic-compare.json"))
invalid = [
  report.merge("include_names" => false),
  report.merge("view" => "quick"),
  report.merge("summary" => report.fetch("summary").merge("apps_added" => -1)),
  report.merge("items" => [report.fetch("items").first.merge("path" => "/Example")])
]
abort "Invalid report accepted" if invalid.any? { |bad| validator.valid?(bad) }
puts "Schema PASS (#{examples.size} examples, #{ARGV.size} generated reports, #{invalid.size} negative cases)"
