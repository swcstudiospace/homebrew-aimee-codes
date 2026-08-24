#!/usr/bin/env bash
# Rewrites Formula/aimee.rb against a released tag with fresh SHA-256 sums.
#
# Usage: ./update-formula.sh v0.1.0
# Env:   AUTO_PUSH=true (set by release.yml) commits and pushes the bump.
set -euo pipefail

TAG="${1:?usage: update-formula.sh <tag>}"
REPO="swcstudiospace/aimeecodes"
FORMULA="Formula/aimee.rb"
VERSION="${TAG#v}"

sha() {
  curl -fsSL "https://github.com/${REPO}/releases/download/${TAG}/$1" |
    shasum -a 256 | awk '{print $1}'
}

SHA_X86_64_LINUX=$(sha "aimee-x86_64-unknown-linux-gnu")
SHA_AARCH64_LINUX=$(sha "aimee-aarch64-unknown-linux-gnu")
SHA_X86_64_DARWIN=$(sha "aimee-x86_64-apple-darwin")
SHA_AARCH64_DARWIN=$(sha "aimee-aarch64-apple-darwin")

mkdir -p "$(dirname "$FORMULA")"
cat > "$FORMULA" <<EOF
class Aimee < Formula
  desc "Aimee Codes - agentic coding assistant CLI"
  homepage "https://github.com/${REPO}"
  version "${VERSION}"

  on_macos do
    if Hardware::CPU.arm?
      url "https://github.com/${REPO}/releases/download/v#{version}/aimee-aarch64-apple-darwin"
      sha256 "${SHA_AARCH64_DARWIN}"
    else
      url "https://github.com/${REPO}/releases/download/v#{version}/aimee-x86_64-apple-darwin"
      sha256 "${SHA_X86_64_DARWIN}"
    end
  end

  on_linux do
    if Hardware::CPU.arm?
      url "https://github.com/${REPO}/releases/download/v#{version}/aimee-aarch64-unknown-linux-gnu"
      sha256 "${SHA_AARCH64_LINUX}"
    else
      url "https://github.com/${REPO}/releases/download/v#{version}/aimee-x86_64-unknown-linux-gnu"
      sha256 "${SHA_X86_64_LINUX}"
    end
  end

  def install
    asset = if OS.mac?
      Hardware::CPU.arm? ? "aimee-aarch64-apple-darwin" : "aimee-x86_64-apple-darwin"
    else
      Hardware::CPU.arm? ? "aimee-aarch64-unknown-linux-gnu" : "aimee-x86_64-unknown-linux-gnu"
    end
    bin.install asset => "aimee"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/aimee --version")
  end
end
EOF

echo "formula updated to ${TAG}"

if [[ "${AUTO_PUSH:-false}" == "true" ]]; then
  git config user.name "aimee-release-bot"
  git config user.email "noreply@aimeecodes.dev"
  git add "$FORMULA"
  git diff --cached --quiet ||
    git commit -m "chore: release ${TAG}" \
      -m "Co-Authored-By: AimeeCodes <noreply@aimeecodes.dev>"
  git push origin main
fi
