class PsuctlPreview < Formula
  desc "Control programmable bench power supplies over USB serial"
  homepage "https://github.com/thoemmi/PsuCtl"
  version "0.1"
  license "MIT"

  bottle do
    root_url "https://ghcr.io/v2/thoemmi/tap"
    manifest_sha256 "b4b454fb47006c0d1d64c5e02f35959848542d41177f1292a8740429d4affad3"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "3b33f7ec41f2f733d2019e2f00c47fe1f83e9f79d2c457775eaf11736ec59ede"
    sha256 cellar: :any_skip_relocation, tahoe:        "38f16e4914927eca1e7e10529008c36e47c67bce951f019db5bfd653b60a6e29"
    sha256 cellar: :any_skip_relocation, arm64_linux:  "86972bb798a27cd9b15aadf59244d65127938447a697f9f7cb486ca3827ca1f9"
    sha256 cellar: :any_skip_relocation, x86_64_linux: "e93348661d5f0f1b5809ca467bcb884442300cd9bd1a5391380feb717d6a72fc"
  end

  on_macos do
    preserve_rpath

    on_arm do
      url "https://github.com/thoemmi/PsuCtl/releases/download/v0.1/psuctl-v0.1-osx-arm64.tar.gz"
      sha256 "1375199638f5ea67351ca6c163d8a7eaea475531b1ab0bb342f7c5591674364e"
    end
    on_intel do
      url "https://github.com/thoemmi/PsuCtl/releases/download/v0.1/psuctl-v0.1-osx-x64.tar.gz"
      sha256 "f1c2f035fe74eb00163258d7b0f2bf6d6f608c5d12a154f2927c539c4bd77681"
    end
  end

  on_linux do
    depends_on "icu4c"

    on_arm do
      url "https://github.com/thoemmi/PsuCtl/releases/download/v0.1/psuctl-v0.1-linux-arm64.tar.gz"
      sha256 "703cd596b853d178f20d8b9d4da7f8669f4d60f7839151fbc9c873b312fa2086"
    end
    on_intel do
      url "https://github.com/thoemmi/PsuCtl/releases/download/v0.1/psuctl-v0.1-linux-x64.tar.gz"
      sha256 "a0be687ac39a7c1dc1140a412690ea409ce425cd7a60d0b84c97e1a6c91bdea8"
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
