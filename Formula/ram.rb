class Ram < Formula
  desc "Show the top apps by RAM usage"
  homepage "https://github.com/joao/homebrew-ram"
  url "https://github.com/joao/homebrew-ram/archive/refs/tags/v1.0.1.tar.gz"
  sha256 "00fd86fb3487d51fae28390999c5c7943baafc63f24f2497ca41ee9f3e866e0e"
  depends_on :macos

  def install
    bin.install "ram.sh" => "ram"
  end

  test do
    assert_match "Top 1 apps", shell_output("#{bin}/ram 1")
  end
end
