#!/bin/sh
# Install or upgrade the Eaglehunt managed-agent runtime on a Linux guest. Run as root.
#
#   sh deploy/install.sh --from <unpacked release dir> --version <x.y.z> --sha256 <release digest> \
#      [--operator-user <user>] [--env-file <staged agent.env>]
#
# Idempotent: re-running the same version re-verifies and restarts nothing unless needed.
#
# --env-file installs a staged settings file as /etc/eaglehunt-agent/agent.env (root:root 0600; systemd
# reads it as root, so the service account cannot open the file) and deletes the staged copy. Only
# the keys in ALLOWED_KEYS are accepted, values must match [A-Za-z0-9._:/,@+=-]*, and no value is
# ever printed. Re-running the same version with a new --env-file rotates settings or the
# OPENROUTER_API_KEY and restarts the service. Without --env-file an existing agent.env is kept.
#
# Layout (all root-owned except the state directory):
#   /opt/eaglehunt-agent/releases/<version>/   immutable release files, incl. vendored node_modules
#   /opt/eaglehunt-agent/current -> releases/<version>   switched atomically after a health check
#   /opt/eaglehunt-agent/install-receipt.json  durable record of what is installed (no secrets)
#   /usr/local/bin/eaglehunt-agentctl          the shim Eaglehunt runs through Boat commands
#   /etc/eaglehunt-agent/agent.env             service settings and model key (root:root 0600)
#   /var/lib/eaglehunt-agent/                  run journal and session history (eaglehunt-agent 0700)
#   /run/eaglehunt-agent/agent.sock            private local socket (0660, group eaglehunt-agent)
set -eu

FROM=""
VERSION=""
SHA256=""
OPERATOR=""
ENV_FILE=""
ALLOWED_KEYS="EAGLEHUNT_AGENT_ID EAGLEHUNT_AGENT_ENGINE EAGLEHUNT_AGENT_MODELS OPENROUTER_API_KEY EAGLEHUNT_AGENT_RUN_TIMEOUT_MS EAGLEHUNT_AGENT_MAX_OUTPUT_TOKENS EAGLEHUNT_AGENT_HISTORY_TURNS EAGLEHUNT_AGENT_HISTORY_BYTES EAGLEHUNT_AGENT_MAX_ACTIVE"
while [ $# -gt 0 ]; do
  case "$1" in
    --from) FROM="$2"; shift 2 ;;
    --version) VERSION="$2"; shift 2 ;;
    --sha256) SHA256="$2"; shift 2 ;;
    --operator-user) OPERATOR="$2"; shift 2 ;;
    --env-file) ENV_FILE="$2"; shift 2 ;;
    *) echo "install: unknown argument" >&2; exit 64 ;;
  esac
done

fail() { echo "install: $1" >&2; exit "${2:-1}"; }

[ "$(id -u)" = "0" ] || fail "must run as root" 77
[ -n "$FROM" ] && [ -d "$FROM/bin" ] || fail "--from must be an unpacked release" 64
echo "$VERSION" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$' || fail "--version must be x.y.z" 64
echo "$SHA256" | grep -Eq '^[0-9a-f]{64}$' || fail "--sha256 must be 64 hex characters" 64
if [ -n "$OPERATOR" ]; then
  echo "$OPERATOR" | grep -Eq '^[a-z_][a-z0-9_-]{0,31}$' || fail "--operator-user is not a user name" 64
fi
if [ -f "$FROM/package-lock.json" ] && [ ! -f "$FROM/node_modules/@earendil-works/pi-agent-core/package.json" ]; then
  fail "release is missing its vendored node_modules (build it with npm run pack:release)" 64
fi
if [ -n "$ENV_FILE" ]; then
  [ -f "$ENV_FILE" ] && [ ! -L "$ENV_FILE" ] || fail "--env-file must be a regular file" 64
  n=0
  while IFS= read -r line || [ -n "$line" ]; do
    n=$((n + 1))
    case "$line" in ''|'#'*) continue ;; esac
    key="${line%%=*}"
    [ "$key" != "$line" ] || fail "--env-file line $n is not KEY=VALUE" 65
    case " $ALLOWED_KEYS " in *" $key "*) ;; *) fail "--env-file line $n uses a key that is not allowed" 65 ;; esac
    value="${line#*=}"
    case "$value" in *[!A-Za-z0-9._:/,@+=-]*) fail "--env-file line $n has a value with characters that are not allowed" 65 ;; esac
    if [ "$key" = EAGLEHUNT_AGENT_MODELS ] && [ "$value" != auto ]; then
      case ",$value," in *,auto,*) fail "--env-file line $n must use auto by itself" 65 ;; esac
    fi
  done < "$ENV_FILE"
fi
command -v systemctl >/dev/null 2>&1 || fail "systemd is required" 69

NODE="$(command -v node || true)"
[ -n "$NODE" ] || fail "node is required (>= 22.19)" 69
NODE="$(readlink -f "$NODE")"
"$NODE" -e 'const [a,b]=process.versions.node.split(".").map(Number);process.exit(a>22||(a===22&&b>=19)?0:1)' \
  || fail "node >= 22.19 is required" 69

BASE=/opt/eaglehunt-agent
DEST="$BASE/releases/$VERSION"
ETC=/etc/eaglehunt-agent

# 1. Service identity, private directories and settings.
getent group eaglehunt-agent >/dev/null 2>&1 || groupadd --system eaglehunt-agent
id eaglehunt-agent >/dev/null 2>&1 || useradd --system --gid eaglehunt-agent --home-dir /var/lib/eaglehunt-agent \
  --no-create-home --shell /usr/sbin/nologin eaglehunt-agent
[ -z "$OPERATOR" ] || usermod -a -G eaglehunt-agent "$OPERATOR"
install -d -o root -g root -m 0755 "$BASE" "$BASE/releases"
install -d -o root -g root -m 0700 "$ETC"
install -d -o eaglehunt-agent -g eaglehunt-agent -m 0700 /var/lib/eaglehunt-agent
ENV_CHANGED=no
if [ -n "$ENV_FILE" ]; then
  # Written under umask 077 next to the target, then renamed: never readable by anyone but root.
  (umask 077 && grep -Ev '^[[:space:]]*(#|$)' "$ENV_FILE" > "$ETC/agent.env.new") || true
  cmp -s "$ETC/agent.env.new" "$ETC/agent.env" 2>/dev/null || ENV_CHANGED=yes
  chown root:root "$ETC/agent.env.new"
  chmod 0600 "$ETC/agent.env.new"
  mv -f "$ETC/agent.env.new" "$ETC/agent.env"
  rm -f "$ENV_FILE"
elif [ ! -f "$ETC/agent.env" ]; then
  (umask 077 && printf 'EAGLEHUNT_AGENT_ENGINE=simulated\n' > "$ETC/agent.env")
fi
chown root:root "$ETC/agent.env"
chmod 0600 "$ETC/agent.env"

# 2. Immutable release directory (copied to a temp name, then renamed into place).
if [ ! -f "$DEST/.complete" ]; then
  TMP="$BASE/releases/.$VERSION.$$"
  rm -rf "$TMP"
  mkdir -p "$TMP"
  cp -R "$FROM/bin" "$FROM/src" "$FROM/deploy" "$FROM/package.json" "$TMP/"
  [ ! -f "$FROM/package-lock.json" ] || cp "$FROM/package-lock.json" "$TMP/"
  [ ! -d "$FROM/node_modules" ] || cp -R "$FROM/node_modules" "$TMP/"
  # Boat may install Node under a login home. ProtectHome would make that binary inaccessible.
  install -m 0755 "$NODE" "$TMP/node"
  "$TMP/node" -e 'process.exit(0)' || fail "Node cannot run from the managed release directory" 69
  printf '%s\n' "$SHA256" > "$TMP/.sha256"
  touch "$TMP/.complete"
  chown -R root:root "$TMP"
  chmod -R u=rwX,go=rX "$TMP"
  rm -rf "$DEST"
  mv "$TMP" "$DEST"
elif [ "$(cat "$DEST/.sha256")" != "$SHA256" ]; then
  fail "version $VERSION is already installed with a different digest" 65
fi

# 3. Shim and unit.
cat > /usr/local/bin/eaglehunt-agentctl.new <<EOF
#!/bin/sh
exec /opt/eaglehunt-agent/current/node /opt/eaglehunt-agent/current/bin/agentctl.js
EOF
chmod 0755 /usr/local/bin/eaglehunt-agentctl.new
mv -f /usr/local/bin/eaglehunt-agentctl.new /usr/local/bin/eaglehunt-agentctl
sed 's#@NODE@#/opt/eaglehunt-agent/current/node#' "$DEST/deploy/eaglehunt-agent.service" > /etc/systemd/system/eaglehunt-agent.service.new
mv -f /etc/systemd/system/eaglehunt-agent.service.new /etc/systemd/system/eaglehunt-agent.service

# 4. Atomic switch, restart, health check, roll back on failure.
PREV="$(readlink "$BASE/current" 2>/dev/null || true)"
ln -sfn "$DEST" "$BASE/current.new"
mv -Tf "$BASE/current.new" "$BASE/current"
systemctl daemon-reload
systemctl enable eaglehunt-agent >/dev/null 2>&1
if [ "$PREV" != "$DEST" ] || [ "$ENV_CHANGED" = yes ] || ! systemctl is-active --quiet eaglehunt-agent; then
  systemctl restart eaglehunt-agent
fi

# The daemon answering health counts as installed; `ready` and `reason` (for example
# credential_missing) are the control plane's to judge, and are printed for the operator.
healthy=no
HEALTH=""
i=0
while [ $i -lt 30 ]; do
  HEALTH="$(printf '{"v":1,"op":"health","payload":{}}' | /usr/local/bin/eaglehunt-agentctl || true)"
  if printf '%s' "$HEALTH" | grep -q '"ok":true'; then
    healthy=yes
    break
  fi
  i=$((i + 1))
  sleep 1
done

if [ "$healthy" != yes ]; then
  systemctl show eaglehunt-agent -p LoadState -p ActiveState -p SubState -p ExecMainStatus >&2 || true
  if [ -n "$PREV" ] && [ "$PREV" != "$DEST" ]; then
    ln -sfn "$PREV" "$BASE/current.new"
    mv -Tf "$BASE/current.new" "$BASE/current"
    systemctl restart eaglehunt-agent || true
  fi
  fail "runtime $VERSION failed its health check" 70
fi

# 5. Durable install receipt (root-owned, no secrets).
cat > "$BASE/install-receipt.json.new" <<EOF
{"version":"$VERSION","sha256":"$SHA256","previous":"$PREV","installed_at":"$(date -u +%Y-%m-%dT%H:%M:%SZ)"}
EOF
chmod 0644 "$BASE/install-receipt.json.new"
mv -f "$BASE/install-receipt.json.new" "$BASE/install-receipt.json"
sync
echo "install: eaglehunt-agent $VERSION healthy"
printf '%s\n' "$HEALTH"
