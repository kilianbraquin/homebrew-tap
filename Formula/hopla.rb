class Hopla < Formula
  desc "Personal task tracker driven by coding agents through an MCP server"
  homepage "https://github.com/kilianbraquin/hopla"
  url "https://github.com/kilianbraquin/hopla/releases/download/v1.16.0/hopla-1.16.0.tar.gz"
  sha256 "0f01e46c264a8341dcf7dcf42748b88cdebdf043eff89370a1a4347caa3ee3db"
  license "MIT"

  depends_on :macos
  depends_on "node"

  def install
    libexec.install Dir["*"]

    # The backend runs as TypeScript sources, which Node refuses under node_modules: it is
    # started from libexec, not installed as a package.
    (bin/"hopla").write <<~SH
      #!/bin/sh
      export HOPLA_PORT="${HOPLA_PORT:-2282}"
      export HOPLA_DATABASE_PATH="${HOPLA_DATABASE_PATH:-$HOME/Library/Application Support/Hopla/hopla.db}"
      export HOPLA_BACKUP_FOLDER="${HOPLA_BACKUP_FOLDER:-$HOME/Library/Application Support/Hopla/backups}"
      exec "#{formula_opt_bin("node")}/node" "#{libexec}/packages/backend/src/index.ts" "$@"
    SH
  end

  def caveats
    <<~EOS
      Start the service, which serves Hopla on http://127.0.0.1:2282:
        brew services start hopla

      Open it in a browser:
        hopla open
    EOS
  end

  service do
    run opt_bin/"hopla"
    keep_alive true
    # The GitHub integration looks for the gh CLI in the PATH of the service before the one of
    # the login shell.
    environment_variables PATH: std_service_path_env
    log_path var/"log/hopla.log"
    error_log_path var/"log/hopla.err.log"
  end

  test do
    port = free_port
    environment = {
      "HOPLA_PORT"          => port.to_s,
      "HOPLA_DATABASE_PATH" => (testpath/"hopla.db").to_s,
      "HOPLA_BACKUP_FOLDER" => (testpath/"backups").to_s,
    }
    pid = spawn(environment, bin/"hopla")
    health_address = "http://127.0.0.1:#{port}/health"
    health = shell_output("curl --silent --retry 10 --retry-connrefused --retry-delay 1 #{health_address}")
    assert_match version.to_s, health
  ensure
    Process.kill("TERM", pid)
    Process.wait(pid)
  end
end
