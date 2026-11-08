#!/usr/bin/env bash
# P4 · Rustgrave Steam 发行构建与 SteamPipe 打包脚本
# 用法：
#   bash tools/build_steam_release.sh [--check-only] [--upload]
#
# 功能：
#   1. 静态门禁校验：验证 project.godot 版本号、use_custom_user_dir="Rustgrave"（Steam Auto-Cloud 固定路径）、
#      export_presets.cfg 中 Windows Desktop 与 Linux/X11 的 custom_features="steam" 门控；
#   2. 导出构建（非 --check-only 时）：调用 Godot Headless 导出 Windows (.exe + .pck) 与 Linux (.x86_64 + .pck) 产物；
#   3. 生成 SteamPipe VDF 配置（build/steampipe/app_build.vdf 等），可选调用 steamcmd 自动上传。

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PROJECT_FILE="$ROOT_DIR/project.godot"
PRESETS_FILE="$ROOT_DIR/export_presets.cfg"
TEMPLATE_DIR="$ROOT_DIR/tools/steampipe"
BUILD_DIR="${RUSTGRAVE_BUILD_DIR:-$ROOT_DIR/build/steam}"

CHECK_ONLY=0
DO_UPLOAD=0
for arg in "$@"; do
	case "$arg" in
		--check-only) CHECK_ONLY=1 ;;
		--upload) DO_UPLOAD=1 ;;
		*)
			echo "Unknown option: $arg" >&2
			exit 2
			;;
	esac
done

APP_VERSION="$(grep -E '^config/version=' "$PROJECT_FILE" | head -n1 | cut -d'"' -f2)"
CUSTOM_DIR_ENABLED="$(grep -E '^config/use_custom_user_dir=' "$PROJECT_FILE" | head -n1 | cut -d'=' -f2)"
CUSTOM_DIR_NAME="$(grep -E '^config/custom_user_dir_name=' "$PROJECT_FILE" | head -n1 | cut -d'"' -f2)"
STEAM_FEATURE_COUNT="$(grep -c '^custom_features="steam"' "$PRESETS_FILE" || true)"
GIT_SHA="$(git -C "$ROOT_DIR" rev-parse --short HEAD 2>/dev/null || echo "local")"

if [[ -z "$APP_VERSION" ]]; then
	echo "[FAIL] Missing config/version in project.godot" >&2
	exit 1
fi
if [[ "$CUSTOM_DIR_ENABLED" != "true" || "$CUSTOM_DIR_NAME" != "Rustgrave" ]]; then
	echo "[FAIL] Steam Auto-Cloud requires use_custom_user_dir=true and custom_user_dir_name=\"Rustgrave\"" >&2
	exit 1
fi
if [[ "$STEAM_FEATURE_COUNT" -lt 2 ]]; then
	echo "[FAIL] Both Windows Desktop and Linux/X11 presets in export_presets.cfg must set custom_features=\"steam\"" >&2
	exit 1
fi

for tpl in app_build_template.vdf depot_windows_template.vdf depot_linux_template.vdf; do
	if [[ ! -f "$TEMPLATE_DIR/$tpl" ]]; then
		echo "[FAIL] Missing SteamPipe template: $TEMPLATE_DIR/$tpl" >&2
		exit 1
	fi
done

echo "[PASS] Steam release preflight verified: Rustgrave v${APP_VERSION} (${GIT_SHA}), Auto-Cloud dir='${CUSTOM_DIR_NAME}', steam presets=${STEAM_FEATURE_COUNT}"

if [[ "$CHECK_ONLY" -eq 1 ]]; then
	exit 0
fi

GODOT_BIN="${GODOT_BIN:-godot}"
WIN_DIR="$BUILD_DIR/windows"
LIN_DIR="$BUILD_DIR/linux"
PIPE_DIR="$BUILD_DIR/steampipe"
mkdir -p "$WIN_DIR" "$LIN_DIR" "$PIPE_DIR/output"

echo "[INFO] Exporting Windows Desktop build..."
"$GODOT_BIN" --headless --path "$ROOT_DIR" --export-release "Windows Desktop" "$WIN_DIR/Rustgrave.exe"

echo "[INFO] Exporting Linux/X11 build..."
"$GODOT_BIN" --headless --path "$ROOT_DIR" --export-release "Linux/X11" "$LIN_DIR/Rustgrave.x86_64"
chmod +x "$LIN_DIR/Rustgrave.x86_64"

STEAM_APP_ID="${STEAM_APP_ID:-480}"
WINDOWS_DEPOT_ID="${WINDOWS_DEPOT_ID:-481}"
LINUX_DEPOT_ID="${LINUX_DEPOT_ID:-482}"
STEAM_BRANCH="${STEAM_BRANCH:-default}"
STEAM_PREVIEW="${STEAM_PREVIEW:-0}"

sed \
	-e "s|__STEAM_APP_ID__|$STEAM_APP_ID|g" \
	-e "s|__APP_VERSION__|$APP_VERSION|g" \
	-e "s|__GIT_SHA__|$GIT_SHA|g" \
	-e "s|__CONTENT_ROOT__|$PIPE_DIR|g" \
	-e "s|__BUILD_OUTPUT__|$PIPE_DIR/output|g" \
	-e "s|__STEAM_BRANCH__|$STEAM_BRANCH|g" \
	-e "s|__STEAM_PREVIEW__|$STEAM_PREVIEW|g" \
	-e "s|__WINDOWS_DEPOT_ID__|$WINDOWS_DEPOT_ID|g" \
	-e "s|__LINUX_DEPOT_ID__|$LINUX_DEPOT_ID|g" \
	"$TEMPLATE_DIR/app_build_template.vdf" > "$PIPE_DIR/app_build.vdf"

sed \
	-e "s|__WINDOWS_DEPOT_ID__|$WINDOWS_DEPOT_ID|g" \
	-e "s|__WINDOWS_CONTENT_DIR__|$WIN_DIR|g" \
	"$TEMPLATE_DIR/depot_windows_template.vdf" > "$PIPE_DIR/depot_windows.vdf"

sed \
	-e "s|__LINUX_DEPOT_ID__|$LINUX_DEPOT_ID|g" \
	-e "s|__LINUX_CONTENT_DIR__|$LIN_DIR|g" \
	"$TEMPLATE_DIR/depot_linux_template.vdf" > "$PIPE_DIR/depot_linux.vdf"

echo "[PASS] Generated SteamPipe VDF manifests in $PIPE_DIR"

if [[ "$DO_UPLOAD" -eq 1 ]]; then
	STEAMCMD_BIN="${STEAMCMD_BIN:-steamcmd}"
	: "${STEAM_USERNAME:?STEAM_USERNAME must be set when using --upload}"
	"$STEAMCMD_BIN" +login "$STEAM_USERNAME" +run_app_build "$PIPE_DIR/app_build.vdf" +quit
fi
