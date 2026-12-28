#!/usr/bin/env bash
set -Eeuo pipefail

on_error() {
  code=$?
  echo "::error::Build script failed at line ${BASH_LINENO[0]}: ${BASH_COMMAND} (exit ${code})"
  exit "${code}"
}
trap on_error ERR

PATCH_URL="https://aka.doubaocdn.com/s/R2tiV8ZJtx"
PATCH_SHA256="974ab84dceea10dbcfd751b18acac2b7f14e464bc8aca7d501b3806e872ae053"
UPSTREAM_URL="https://github.com/jiangtian616/JHenTai/archive/f6996bb9ef6f18a695c512b58f9d94c757d5ec52.tar.gz"
UPSTREAM_FALLBACK_URL="https://codeload.github.com/jiangtian616/JHenTai/tar.gz/f6996bb9ef6f18a695c512b58f9d94c757d5ec52"
EXPECTED_VERSION="8.0.18+352"
EXPECTED_BUNDLE_ID="top.jtmonster.jhentai.hengtai"
EXPECTED_DISPLAY_NAME="JHenTai亨泰版"

download() {
  local url="$1"
  local out="$2"
  echo "Downloading ${url} -> ${out}"
  curl -fL --http1.1 --retry 10 --retry-all-errors --retry-delay 5 \
    --connect-timeout 30 --max-time 600 -o "${out}" "${url}"
}

mkdir -p /tmp/jh-ci-hengtai-v15
download "$PATCH_URL" /tmp/jh-ci-hengtai-v15/custom.patch.gz
printf '%s  /tmp/jh-ci-hengtai-v15/custom.patch.gz\n' "$PATCH_SHA256" | shasum -a 256 -c -
gunzip -c /tmp/jh-ci-hengtai-v15/custom.patch.gz > /tmp/jh-ci-hengtai-v15/custom.patch

if ! download "$UPSTREAM_URL" /tmp/jh-ci-hengtai-v15/upstream.tar.gz; then
  echo "Primary archive URL failed, trying codeload fallback"
  download "$UPSTREAM_FALLBACK_URL" /tmp/jh-ci-hengtai-v15/upstream.tar.gz
fi
tar -xzf /tmp/jh-ci-hengtai-v15/upstream.tar.gz --strip-components=1
git apply --whitespace=nowarn /tmp/jh-ci-hengtai-v15/custom.patch

echo "=== Verify fused source tree ==="
grep -q "^version: ${EXPECTED_VERSION}" pubspec.yaml
test -f ios/Flutter/HengTai.xcconfig
grep -q '^JH_BUNDLE_ID_SUFFIX = \.hengtai$' ios/Flutter/HengTai.xcconfig
grep -q '^JH_PRODUCT_BUNDLE_IDENTIFIER = \$(JH_BASE_BUNDLE_ID)\$(JH_BUNDLE_ID_SUFFIX)$' ios/Flutter/HengTai.xcconfig
grep -q '^JH_DISPLAY_NAME = JHenTai亨泰版$' ios/Flutter/HengTai.xcconfig
test "$(grep -c 'PRODUCT_BUNDLE_IDENTIFIER = "\$(JH_PRODUCT_BUNDLE_IDENTIFIER)";' ios/Runner.xcodeproj/project.pbxproj)" = "3"
if grep -q 'PRODUCT_BUNDLE_IDENTIFIER = top.jtmonster.jhentai;' ios/Runner.xcodeproj/project.pbxproj; then
  echo "Error: original JHenTai bundle id is still configured" >&2
  exit 1
fi
if grep -R -q 'com.guoapp.app' ios; then
  echo "Error: forbidden legacy bundle id remains in ios/" >&2
  exit 1
fi
test -f ios/Runner/HengTaiPlugin.swift
grep -q 'top.jtmonster.jhentai.hengtai/device' ios/Runner/HengTaiPlugin.swift
test -f lib/src/hengtai/shell/hengtai_shell_page.dart
test -f lib/src/pages/layout/mobile_v2/mobile_root_sections.dart
grep -q 'class MobileRootSections' lib/src/pages/layout/mobile_v2/mobile_root_sections.dart
grep -q 'final Widget Function() mangaBodyBuilder' lib/src/pages/layout/mobile_v2/mobile_root_sections.dart
grep -q 'mangaBodyBuilder()' lib/src/pages/layout/mobile_v2/mobile_root_sections.dart
grep -q 'MobileRootSections(mangaBodyBuilder: buildMangaBody)' lib/src/pages/layout/mobile_v2/mobile_layout_page_v2.dart
grep -q 'manga tab 1' test/hengtai_shell_layout_test.dart
grep -q 'StackFit.expand' lib/src/pages/layout/mobile_v2/mobile_root_sections.dart
grep -q 'class MobileTwoLevelNavigationBar' lib/src/pages/layout/mobile_v2/mobile_bottom_navigation_bar.dart
grep -q "label: '本子'" lib/src/pages/layout/mobile_v2/mobile_bottom_navigation_bar.dart
grep -q 'class MangaSecondaryNavigationBar' lib/src/pages/layout/mobile_v2/mobile_bottom_navigation_bar.dart
grep -q 'class HengTaiRootSection' lib/src/hengtai/shell/hengtai_shell_page.dart
grep -q 'styleSetting.actualLayout == LayoutMode.desktop' lib/src/pages/setting/setting_page.dart
test -f lib/src/hengtai/novel/presentation/novel_reader_page.dart
test -f lib/src/hengtai/novel/domain/novel_pagination.dart
test -f lib/src/hengtai/migration/data/hengtai_old_resource_import_service.dart
test -f lib/src/hengtai/audio/data/jasmr_database.dart
test -f lib/src/hengtai/video/presentation/hengtai_video_shell_page.dart
grep -q 'StackFit.expand' lib/src/hengtai/shell/hengtai_shell_page.dart
test "$(grep -c 'IntrinsicHeight' lib/src/hengtai/video/presentation/hengtai_video_shell_page.dart)" = "2"
test -f lib/src/hengtai/video/presentation/hengtai_video_work_detail_page.dart
test -f lib/src/hengtai/video/presentation/hengtai_video_news_feed.dart
test -f lib/src/hengtai/video/presentation/hengtai_video_source_management_page.dart
test -f lib/src/hengtai/video/presentation/hengtai_video_snapshots_page.dart
test -f lib/src/hengtai/video/data/video_source_preferences.dart
test -f lib/src/hengtai/video/data/video_news_service.dart
test -f test/hengtai_video_news_and_sources_test.dart
test -f test/hengtai_shell_layout_test.dart
test -f scripts/verify_ios_hengtai_ipa.sh
test -f test/ios_hengtai_identity_test.dart
test -f assets/icon/JHenTai-hengtai-square.png
grep -q 'class HengTaiOldResourceImportService' lib/src/hengtai/migration/data/hengtai_old_resource_import_service.dart
grep -q '旧版迁移批注' lib/src/hengtai/novel/presentation/novel_reader_page.dart
grep -q 'mergeLocalMetaValue' lib/src/hengtai/migration/data/legacy_transfer_import_service.dart
test -f lib/src/hengtai/web/presentation/hengtai_link_launcher.dart
test -f lib/src/hengtai/core/network/hengtai_network_factory.dart
grep -q 'class HengTaiProxyRefreshInterceptor' lib/src/hengtai/core/network/hengtai_network_factory.dart
grep -q "appBar: AppBar(title: const Text('音频'), centerTitle: true)" lib/src/hengtai/audio/presentation/hengtai_audio_shell_page.dart
test "$(grep -o 'Icon-App-' ios/Runner/Assets.xcassets/AppIcon.appiconset/Contents.json | wc -l | tr -d ' ')" -ge 20

python3 - <<'PY'
import plistlib
for p in ('ios/Runner/Info.plist', 'ios/Runner/Info-Debug.plist'):
    with open(p, 'rb') as f:
        d = plistlib.load(f)
    assert d.get('CFBundleDisplayName') == '$(JH_DISPLAY_NAME)', (p, d.get('CFBundleDisplayName'))
    assert d.get('CFBundleName') == '$(JH_DISPLAY_NAME)', (p, d.get('CFBundleName'))
    assert d.get('CFBundleIdentifier') == '$(PRODUCT_BUNDLE_IDENTIFIER)', (p, d.get('CFBundleIdentifier'))
print('Info.plist identity placeholders verified')
PY

echo "=== Flutter toolchain ==="
flutter --version
git config --global core.longpaths true
flutter pub get
flutter test test/ios_hengtai_identity_test.dart
flutter test test/hengtai_video_news_and_sources_test.dart
flutter test test/mobile_bottom_navigation_bar_test.dart
flutter test test/hengtai_shell_layout_test.dart
flutter test test/hengtai_audio_shell_test.dart
flutter test test/hengtai_novel_web_reader_sheets_test.dart
flutter precache --ios

echo "=== CocoaPods ==="
(
  cd ios
  pod --version
  rm -rf Pods Podfile.lock
  pod install --repo-update || pod install
)

echo "=== Xcode build ==="
xcodebuild -version
xcodebuild -resolvePackageDependencies \
  -workspace ios/Runner.xcworkspace \
  -scheme Runner \
  -configuration Release

flutter build ios -t lib/src/main.dart --release --no-codesign
test -d build/ios/iphoneos/Runner.app

VERSION="$(grep -m1 '^version:' pubspec.yaml | sed 's/^version:[[:space:]]*//' | tr -d '\r')"
if [[ "$VERSION" != "$EXPECTED_VERSION" ]]; then
  echo "Unexpected version: $VERSION" >&2
  exit 1
fi
IPA_NAME="JHenTai-HengTai-${VERSION}-ios-unsigned.ipa"
rm -rf build/Payload "build/${IPA_NAME}"
mkdir -p build/Payload
cp -R build/ios/iphoneos/Runner.app build/Payload/Runner.app
(cd build && zip -9 -r "$IPA_NAME" Payload)

echo "=== Verify packaged IPA ==="
bash scripts/verify_ios_hengtai_ipa.sh "build/${IPA_NAME}"
python3 - "build/${IPA_NAME}" "$EXPECTED_VERSION" "$EXPECTED_BUNDLE_ID" "$EXPECTED_DISPLAY_NAME" <<'PY'
import plistlib
import sys
import zipfile

ipa, version, bundle_id, display_name = sys.argv[1:5]
short_version, build_number = version.split('+', 1)
with zipfile.ZipFile(ipa) as z:
    names = set(z.namelist())
    assert 'Payload/Runner.app/Runner' in names
    assert 'Payload/Runner.app/Frameworks/Flutter.framework/Flutter' in names
    with z.open('Payload/Runner.app/Info.plist') as f:
        info = plistlib.load(f)

expected = {
    'CFBundleIdentifier': bundle_id,
    'CFBundleDisplayName': display_name,
    'CFBundleName': display_name,
    'CFBundleShortVersionString': short_version,
    'CFBundleVersion': build_number,
}
for key, value in expected.items():
    actual = info.get(key)
    assert actual == value, f'{key}: expected {value!r}, got {actual!r}'
print('IPA identity verified:', expected)
PY

ls -lh "build/${IPA_NAME}"
shasum -a 256 "build/${IPA_NAME}"
if [[ -n "${GITHUB_OUTPUT:-}" ]]; then
  printf 'ipa_name=%s\n' "$IPA_NAME" >> "$GITHUB_OUTPUT"
  printf 'ipa_path=build/%s\n' "$IPA_NAME" >> "$GITHUB_OUTPUT"
fi
