class PsuctlPreview < Formula
  desc "Control programmable bench power supplies over USB serial"
  homepage "https://github.com/thoemmi/PsuCtl"
  version "0.4"
  license "MIT"

  bottle do
    root_url "https://ghcr.io/v2/thoemmi/tap"
    manifest_sha256 "b39cd76c66c4a5fea4a670e09368c8b55063e412723f4668a6049ab105a9b185"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "2a5c67392bcd485e45adb45f4572d8347e7fe2577a9ec06eb50a868bafbe6752"
    sha256 cellar: :any_skip_relocation, tahoe:        "eae5d6c59384ae3919c8e46f16181df2f5fef8d1569dd5e138ce9b233884095a"
    sha256 cellar: :any_skip_relocation, arm64_linux:  "eb46cb7c53cebb7bc8d59d9b2b8f4f14f9e833a587509683d960d65fa6c08da4"
    sha256 cellar: :any_skip_relocation, x86_64_linux: "592aa5ec1c49da44fb2f569e97539c2b5c2332de03d838fdfd2f89b17827fb82"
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
