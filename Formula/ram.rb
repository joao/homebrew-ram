class Ram < Formula
  desc "Show the top apps by RAM usage"
  homepage "https://github.com/joao/homebrew-ram"
  url "https://github.com/joao/homebrew-ram/archive/refs/tags/v1.0.0.tar.gz"
  sha256 "e71a12a539a57e4568b39e10a8071f7da8f4d45796bb597516074ed4688a90be"
  depends_on :macos

  def install
    bin.install "ram.sh" => "ram"
  end

  test do
    assert_match "Top 1 apps", shell_output("#{bin}/ram 1")
  end
end
