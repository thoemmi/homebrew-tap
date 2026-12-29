class Psuctl < Formula
  desc "Control programmable bench power supplies over USB serial"
  homepage "https://github.com/thoemmi/PsuCtl"
  version "0.2"
  license "MIT"

  bottle do
    root_url "https://ghcr.io/v2/thoemmi/tap"
    manifest_sha256 "0e20d6ae3d18737fcd7c7bfe3457cdaa1a7a80dcd4364699ef9e825372130173"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "1d2c954d005b30e2cdb3c69c79eabea2f412bf839a7710be26bf3857199af0ee"
    sha256 cellar: :any_skip_relocation, tahoe:        "e37dbc12da2499f6059eb82bef8b6d1684ab02d1aeaeca58f7562af7643edabe"
    sha256 cellar: :any_skip_relocation, arm64_linux:  "0f1a9cd3cb7287a668c295c6a5d88ea55233d0278d75feb46d72136bc6c15461"
    sha256 cellar: :any_skip_relocation, x86_64_linux: "0a0fc49e5ede342f912826e7ce6b3f6232a901e3913d591885d8069fb12c8d87"
  end

  on_macos do
    preserve_rpath

    on_arm do
      url "https://github.com/thoemmi/PsuCtl/releases/download/v0.2/psuctl-v0.2-osx-arm64.tar.gz"
      sha256 "ada4f17d412955ac3c803fb87c369352d3c5e7a208f6ad3574bf269848536d5f"
    end
    on_intel do
      url "https://github.com/thoemmi/PsuCtl/releases/download/v0.2/psuctl-v0.2-osx-x64.tar.gz"
      sha256 "af3e73e37173d063a9a01051d5fdd594ac333b2df3fe715a6f177fd01c225734"
    end
  end

  on_linux do
    depends_on "icu4c"

    on_arm do
      url "https://github.com/thoemmi/PsuCtl/releases/download/v0.2/psuctl-v0.2-linux-arm64.tar.gz"
      sha256 "ad727d9c1b2e40f34768acac61ad7c5975ff0414f9d697d0ec5a838e572ea261"
    end
    on_intel do
      url "https://github.com/thoemmi/PsuCtl/releases/download/v0.2/psuctl-v0.2-linux-x64.tar.gz"
      sha256 "f0036451d78f673a15ec17c2e436fc3347630ff8c125ef2bc727f29ae8cbba5b"
    end
  end

  head do
    url "https://github.com/thoemmi/PsuCtl.git", branch: "main"

    # Homebrew no longer ships the .NET SDK for Intel Macs.
    if OS.linux? || Hardware::CPU.arm?
      depends_on "dotnet" => :build
      depends_on "brotli"
      depends_on "openssl@4"
      depends_on "zstd"
    end
  end

  def install
    if build.head?
      ENV["DOTNET_CLI_TELEMETRY_OPTOUT"] = "1"
      ENV["DOTNET_GENERATE_ASPNET_CERTIFICATE"] = "false"
      if OS.mac? && Hardware::CPU.intel?
        ENV.prepend_path "PATH", "/usr/local/share/dotnet"
      else
        ENV.prepend_path "LIBRARY_PATH", HOMEBREW_PREFIX/"lib"
      end
      system "dotnet", "publish", "src/ThomasFreudenberg.PsuCtl.Cli", "--disable-build-servers",
             "-c", "Release", "-o", "publish"
    end

    dir = build.head? ? buildpath/"publish" : buildpath
    prefix.install dir/"THIRD-PARTY-NOTICES.txt", dir/"notices", dir/"assets"
    libexec.install dir/"psuctl", dir/shared_library("libSystem.IO.Ports.Native")

    if OS.linux?
      # Native AOT loads ICU dynamically when opening a serial port.
      (bin/name).write_env_script libexec/"psuctl",
        LD_LIBRARY_PATH: "#{HOMEBREW_PREFIX}/opt/icu4c/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
    else
      bin.install_symlink libexec/"psuctl" => name
    end
  end

  test do
    %w[THIRD-PARTY-NOTICES.txt assets/psuctl.svg notices/dotnet-runtime.txt notices/system.io.ports.txt].each do |file|
      assert_predicate prefix/file, :size?
    end

    reported = shell_output("#{bin}/#{name} --version").strip
    assert_equal version.to_s, reported unless version.head?
    shell_output("#{bin}/#{name} ports")

    # Opening a missing port loads the native serial library without using hardware.
    shell_output("#{bin}/#{name} measure #{testpath}/missing-port 2>&1", 1)
  end
end
