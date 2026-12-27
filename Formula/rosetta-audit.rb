class RosettaAudit < Formula
  desc "Inspect macOS apps, helpers, plugins and drivers for Intel-only binaries"
  homepage "https://github.com/rogeriopradoj/homebrew-rosetta-audit"
  url "https://github.com/rogeriopradoj/homebrew-rosetta-audit/releases/download/v0.6.0/rosetta-audit-0.6.0.tar.gz"
  sha256 "c633f2717a57d5b09bded74f3a20694f08919b2cafe09271c720a32cc5e32680"
  license "MIT"

  depends_on :macos

  def install
    bin.install "bin/rosetta-audit"
    pkgshare.install "docs/report.schema.json", "docs/runtime.schema.json"
  end

  test do
    assert_equal "rosetta-audit #{version}", shell_output("#{bin}/rosetta-audit --version").strip
    assert_match "--running --correlate", shell_output("#{bin}/rosetta-audit --help")
    runtime = JSON.parse((pkgshare/"runtime.schema.json").read)
    assert_equal 2, runtime.dig("properties", "schema_version", "const")
    assert_equal %w[running correlate], runtime.dig("properties", "mode", "enum")
    contents = testpath/"Example.app/Contents"
    (contents/"MacOS").mkpath
    (contents/"Info.plist").write <<~PLIST
      <plist version="1.0"><dict>
        <key>CFBundleExecutable</key><string>Example</string>
        <key>CFBundleIdentifier</key><string>com.microsoft.VSCode</string>
      </dict></plist>
    PLIST
    (contents/"MacOS/Example").write "#!/bin/sh\nexit 1\n"
    assert_match "script=1 unknown=0", shell_output("#{bin}/rosetta-audit --path Example.app")
    # Synthetic x86_64 Mach-O header without executable code.
    (contents/"MacOS/Helper").binwrite [0xfeedfacf, 0x01000007, 3, 2, 0, 0, 0, 0].pack("V8")
    assert_match "intel_components=1", shell_output("#{bin}/rosetta-audit --grouped --path Example.app")
    assert_match "Embedded Intel files: 1", shell_output("#{bin}/rosetta-audit --summary --path Example.app")
    system bin/"rosetta-audit", "--path", "Example.app", "--snapshot", "before.ra1"
    (contents/"MacOS/Helper").binwrite [0xfeedfacf, 0x0100000c, 0, 2, 0, 0, 0, 0].pack("V8")
    system bin/"rosetta-audit", "--path", "Example.app", "--snapshot", "after.ra1"
    report = shell_output("#{bin}/rosetta-audit --compare before.ra1 after.ra1")
    assert_match "Intel components: 1 -> 0 (net -1)", report
    assert_match "Helper: intel -> arm64 [-Intel]", report
    assert_path_exists pkgshare/"report.schema.json"
    system bin/"rosetta-audit", "--compare", "before.ra1", "after.ra1",
           "--json", "changes.json", "--markdown", "changes.md"
    changes = JSON.parse((testpath/"changes.json").read)
    assert_equal 1, changes.fetch("schema_version")
    assert_equal(-1, changes.dig("summary", "intel_delta"))
    markdown = (testpath/"changes.md").read
    assert_match "Intel components", markdown
    refute_match "Example.app", markdown

    (contents/"MacOS/Example").binwrite [0xfeedfacf, 0x01000007, 3, 2, 0, 0, 0, 0].pack("V8")
    research = shell_output("#{bin}/rosetta-audit --research --path Example.app")
    assert_match "Same-product: Visual Studio Code", research
    assert_match "Source reviewed", research
    summary = shell_output("#{bin}/rosetta-audit --research --summary --path Example.app")
    assert_match "Catalog coverage: 1/1 (100.0%)", summary
    refute_match "Example.app", summary
  end
end
