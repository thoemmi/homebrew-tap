class Psuctl < Formula
  desc "Control programmable bench power supplies over USB serial"
  homepage "https://github.com/thoemmi/PsuCtl"
  version "0.3"
  license "MIT"

  bottle do
    root_url "https://ghcr.io/v2/thoemmi/tap"
    manifest_sha256 "cb65a9932793f4b7ac75d38c17b0d5e76cf702288097d1045444e533f853a009"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "66593cb23262f21e1350a137c23b253906a0a1ac66805c9f8db13564bff9697d"
    sha256 cellar: :any_skip_relocation, tahoe:        "ae0922cbecf7374a5207f502805910f84d9203e3e4c931789572d3e71545c34b"
    sha256 cellar: :any_skip_relocation, arm64_linux:  "01f8452e23e37ee3b07c500cdc4f79af2f463bda9d5f153b7fa9a110abb10dc0"
    sha256 cellar: :any_skip_relocation, x86_64_linux: "98fceebc87db95c4a011fd0a0fcf1877ec8d23c9b7f12a4db33d46126c6f38a2"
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
