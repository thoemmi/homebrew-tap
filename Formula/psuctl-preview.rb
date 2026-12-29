class PsuctlPreview < Formula
  desc "Control programmable bench power supplies over USB serial"
  homepage "https://github.com/thoemmi/PsuCtl"
  version "0.2"
  license "MIT"

  bottle do
    root_url "https://ghcr.io/v2/thoemmi/tap"
    manifest_sha256 "959716c2c9b89936d92dfb5b7f5e91757edddf927ebfc25569893509497b30a0"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "3f729ec360c109ec72c76cc5509db0220b05e3adb7dc7b1044acd64edcb2b6ff"
    sha256 cellar: :any_skip_relocation, tahoe:        "d2c2a2d5630cf71972ddd3af6db5a5698ebc751c16a86a7ca241eff851d3c78c"
    sha256 cellar: :any_skip_relocation, arm64_linux:  "c7044c7f8e11f6cb919abe2d4ecfd2a8039e4d79f88cf09fade0b995c19dfee4"
    sha256 cellar: :any_skip_relocation, x86_64_linux: "8c7596584dcf9300f7ea6764dd35e8a02aea08cb0118a280b8a85801ca6721ed"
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
