class RosettaAudit < Formula
  desc "Inspect macOS apps for Intel-only main executables"
  homepage "https://github.com/rogeriopradoj/homebrew-rosetta-audit"
  url "https://github.com/rogeriopradoj/homebrew-rosetta-audit/releases/download/v0.1.0/rosetta-audit-0.1.0.tar.gz"
  sha256 "0b6f16bfc22958946be2a63deedd6e537933d3bbe42e68f372ddaecf53ce1e18"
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
  end
end
