class PsuctlPreview < Formula
  desc "Control programmable bench power supplies over USB serial"
  homepage "https://github.com/thoemmi/PsuCtl"
  version "0.3"
  license "MIT"

  bottle do
    root_url "https://ghcr.io/v2/thoemmi/tap"
    manifest_sha256 "a9c6eda5dcad88368c7933be3f808ce9170f22a3c5e7f865af9c825c462d55f8"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "469d3673c230f346204e795bb87d8ad2414e03f07cd0de33ccae0bb980d39f70"
    sha256 cellar: :any_skip_relocation, tahoe:        "bf9adc6c9c36c13607b2114f6a8602e751498826a650185fd37b6a478e32e3d9"
    sha256 cellar: :any_skip_relocation, arm64_linux:  "4fd57fd96de9491e2dd4c005790dd868efd395332aa909da6b6b4d99179c240c"
    sha256 cellar: :any_skip_relocation, x86_64_linux: "81561270d741c7073a84e5f1a99ed933019e66f45e646ba268a88ac3de7e3bc5"
  end

  on_macos do
    preserve_rpath

    on_arm do
      url "https://github.com/thoemmi/PsuCtl/releases/download/v0.3/psuctl-v0.3-osx-arm64.tar.gz"
      sha256 "5f867a0901c0ac100012b65806d4d0e7602c0ef79d2a9cd70bec5df8b1ccd34d"
    end
    on_intel do
      url "https://github.com/thoemmi/PsuCtl/releases/download/v0.3/psuctl-v0.3-osx-x64.tar.gz"
      sha256 "2c0ee8af1a1aad04abf59e0b51e56c6c76803e67486a44ca6d5045e9ae81eeaf"
    end
  end

  on_linux do
    depends_on "icu4c"

    on_arm do
      url "https://github.com/thoemmi/PsuCtl/releases/download/v0.3/psuctl-v0.3-linux-arm64.tar.gz"
      sha256 "5fb570673f54e8ce06238f112caec812f1b58d0ed0891b20b398f2d211f301cb"
    end
    on_intel do
      url "https://github.com/thoemmi/PsuCtl/releases/download/v0.3/psuctl-v0.3-linux-x64.tar.gz"
      sha256 "62dd3e3f7379565b79062214a97617fb0fd459d185b75e52107879316d78c02c"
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
    shell_output("#{bin}/#{name} measure --port #{testpath}/missing-port 2>&1", 1)
  end
end
