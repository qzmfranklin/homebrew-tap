# Homebrew formula for styler.
#
# The SSoT for the tap's styler formula (plan modules/styler/plan/0001-06
# row 6.4, the yag release model): the builder pushes this file to the tap
# repo (qzmfranklin/homebrew-tap, tapped as qzmfranklin/tap) as
# Formula/styler.rb -- `brew install qzmfranklin/tap/styler`. Unlike yag's
# rules_brew-rendered recipe this formula is HAND-MAINTAINED here: the
# package it installs (bin/ + libexec/node_modules +
# share/styler/configs, plan 0001-06's design) is not the renderer's
# single-binary shape, and the assets ride row 6.3's artifact_publish
# channel, not a brew_artifact. The version spells 1.0.0 here AND in
# release/version.bzl (the module's pin): a bump moves both, and the
# publish re-fills the sha256 pins below.
class Styler < Formula
  desc "Multi-language code formatter: every language slot behind one CLI"
  homepage "https://github.com/qzmfranklin/homebrew-tap"
  # Platform choice lives in the argument, not in an on_macos block: brew
  # does not allow `url`/`sha256` inside an on_system block (the standing
  # rules_brew note; brew's own rubocop rejects it). The per-platform
  # entries below ARE the per-platform url/sha256 dispatch, spelled the
  # only legal way.
  # The assets are row 6.3's per-exec-platform tarballs: darwin arm64 +
  # linux amd64 (plan 0001-06's recorded per-arch darwin fallback --
  # universal is not buildable yet). The package is multi-file, so the
  # release grammar's non-windows form applies: .tar.xz, the derived tag
  # styler-{semver}, one release per product-version, no .sha256 sidecar.
  url on_system_conditional(
    macos: "https://github.com/qzmfranklin/homebrew-tap/releases/download/styler-1.0.0/styler-1.0.0-darwin-arm64.tar.xz",
    linux: "https://github.com/qzmfranklin/homebrew-tap/releases/download/styler-1.0.0/styler-1.0.0-linux-amd64.tar.xz",
  )
  version "1.0.0"
  # PENDING pins (row 6.4): the tarballs are not cut yet. Row 6.3's publish
  # (artifact_publish --config=release, the self-rewriting-pin discipline)
  # fills each digest from the bytes it actually uploads, and the builder
  # pushes the filled file to the tap. Never hand-edit a digest here -- a
  # wrong pin is a broken install on every user's machine, not a build
  # failure. "PENDING" (not all-zero hex) so an unfilled push fails the
  # install loudly instead of installing unverifiable bytes.
  sha256 on_system_conditional(
    macos: "2e1d39f83781acf4eda0a4fb0b2d69540637dcddd1cc1c6100deeca621a2e07f",
    linux: "485344d11d4eda85cf780753e55b4d6970e0940d9f30938086c6d5484e95a1e7",
  )
  license :cannot_represent

  # The steering's ruling (plan 0001-06): the JRE and Node ship OUTSIDE the
  # tap -- those toolchains are NEVER vendored into the package. ktfmt
  # rides brew's openjdk (`java -jar`), prettier and its plugins ride
  # brew's node over libexec/node_modules.
  depends_on "node"
  depends_on "openjdk"

  def install
    # The tarball IS the package layout (plan 0001-06's design): bin/
    # holds the styler CLI, every slot binary (gofumpt, rustfmt, ruff,
    # shfmt, the in-house starlark formatter, jsonnetfmt, yamlfmt,
    # swiftformat, clang-format) and ktfmt.jar; libexec/node_modules holds
    # prettier and its plugins; share/styler/configs holds the pinned
    # config snapshots the CLI reads at runtime (NEVER the repo's
    # owning-module copies).
    bin.install Dir["bin/*"]
    libexec.install Dir["libexec/*"]
    (share/"styler").install Dir["share/styler/*"]

    # Ad-hoc codesign on macOS (the house rule, rules_brew's renderer): the
    # cut binaries are unsigned, and macOS refuses to exec an unsigned or
    # stale-signed Mach-O. This package carries MANY Mach-Os (the CLI and
    # every slot tool), so each is signed in turn; ktfmt.jar and any
    # script wrapper are skipped -- codesign refuses a non-Mach-O. chmod
    # first: Homebrew stages files read-only, and both xattr and codesign
    # need to WRITE.
    if OS.mac?
      bin.children.each do |path|
        next unless path.file?
        magic = File.binread(path, 4)
        next unless ["\xcf\xfa\xed\xfe", "\xce\xfa\xed\xfe", "\xca\xfe\xba\xbe"].include?(magic)
        chmod 0755, path
        system "/usr/bin/xattr", "-cr", path
        system "/usr/bin/codesign", "--force", "--sign", "-", path
      end
    end
  end

  test do
    # The yag discipline: the version verb answers the baked-in release
    # pin, so the formula's own version stanza is the oracle -- the same
    # smoke every named host runs at each cut (plan 0001-06 row 6.6).
    assert_match version.to_s, shell_output("#{bin}/styler version")
  end
end
