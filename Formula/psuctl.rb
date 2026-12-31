class Psuctl < Formula
  desc "Control programmable bench power supplies over USB serial"
  homepage "https://github.com/thoemmi/PsuCtl"
  version "0.4"
  license "MIT"

  bottle do
    root_url "https://ghcr.io/v2/thoemmi/tap"
    manifest_sha256 "4796ed558c284a609cc1feb936a9eb36bdc13dbe1ce3f559a3b322adea8dd350"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "eaf1c47218eba88c14561d5927a1b9214e11d2a469700271cbe890946af81235"
    sha256 cellar: :any_skip_relocation, tahoe:        "9a588b7ec31f2f8f38ba8421975f7fd12941cbb225696e95e8c2a863b42d86fe"
    sha256 cellar: :any_skip_relocation, arm64_linux:  "80748660240c810243768847a6a444f44edffffe19b15fcebdd0bc0fde269b0b"
    sha256 cellar: :any_skip_relocation, x86_64_linux: "3471db59520a6cd5ca45a47845096d0454d06d6e678694ab040788040c881841"
  end

  on_macos do
    preserve_rpath

    on_arm do
      url "https://github.com/thoemmi/PsuCtl/releases/download/v0.4/psuctl-v0.4-osx-arm64.tar.gz"
      sha256 "57623cf002b25711fbe6f58ed43e1a6b7c66212e293b01976a4b4304d7463021"
    end
    on_intel do
      url "https://github.com/thoemmi/PsuCtl/releases/download/v0.4/psuctl-v0.4-osx-x64.tar.gz"
      sha256 "bf2981968c671d1fe94b8e3cb93fcb9d399b3b09326332a242c108990866eb25"
    end
  end

  on_linux do
    depends_on "icu4c"

    on_arm do
      url "https://github.com/thoemmi/PsuCtl/releases/download/v0.4/psuctl-v0.4-linux-arm64.tar.gz"
      sha256 "3df920e32e4eef1280addb3a15d7ee45c4b41a562faf641151e2afe4c36f11db"
    end
    on_intel do
      url "https://github.com/thoemmi/PsuCtl/releases/download/v0.4/psuctl-v0.4-linux-x64.tar.gz"
      sha256 "3aa0d1906d405d2b2c57b98a7f5c8a6830247174f3a42f8ce25f091b0ddfb96e"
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
    %w[
      THIRD-PARTY-NOTICES.txt assets/psuctl.svg
      notices/dotnet-runtime.txt notices/system.io.ports.txt notices/modelcontextprotocol.txt
    ].each do |file|
      assert_predicate prefix/file, :size?
    end

    reported = shell_output("#{bin}/#{name} --version").strip
    assert_equal version.to_s, reported unless version.head?
    shell_output("#{bin}/#{name} ports")

    # Opening a missing port loads the native serial library without using hardware.
    shell_output("#{bin}/#{name} measure --port #{testpath}/missing-port 2>&1", 1)
  end
end
