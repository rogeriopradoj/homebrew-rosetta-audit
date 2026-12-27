class RosettaAudit < Formula
  desc "Inspect macOS apps, helpers, plugins and drivers for Intel-only binaries"
  homepage "https://github.com/rogeriopradoj/homebrew-rosetta-audit"
  url "https://github.com/rogeriopradoj/homebrew-rosetta-audit/releases/download/v0.3.0/rosetta-audit-0.3.0.tar.gz"
  sha256 "c23cea35be990d556986a09e9a8bce6602737f8ff3abf0573173e6ebcb8f7e11"
  license "MIT"

  depends_on :macos

  def install
    bin.install "bin/rosetta-audit"
  end

  test do
    assert_equal "rosetta-audit #{version}", shell_output("#{bin}/rosetta-audit --version").strip
    contents = testpath/"Example.app/Contents"
    (contents/"MacOS").mkpath
    (contents/"Info.plist").write <<~PLIST
      <plist version="1.0"><dict>
        <key>CFBundleExecutable</key><string>Example</string>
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
  end
end
