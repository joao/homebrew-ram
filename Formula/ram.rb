class Ram < Formula
  desc "Show the top apps by RAM usage"
  homepage "https://github.com/joao/homebrew-ram"
  url "https://github.com/joao/homebrew-ram/archive/refs/tags/v1.1.0.tar.gz"
  sha256 "a47c55b5abe30379d73ae1cdb1b1b6fac8706bf087d30dfc1d74c2496ee1c6a8"
  depends_on :macos

  def install
    bin.install "ram.sh" => "ram"
  end

  test do
    assert_match "Top 1 apps", shell_output("#{bin}/ram 1")
  end
end
