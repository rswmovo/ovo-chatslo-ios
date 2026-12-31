#!/bin/bash
# iOS 构建：编译 Source 下全部模块 → 链接 → 打包 ipa
set -e
# 版本号只在这里改，构建时自动写进两个 Info.plist
VER=${VER:-3.0.67}
VCODE=${VCODE:-467}
cd "$(dirname "$0")"

# 工具链用环境变量传入，脚本里不写死任何本机路径
ZIG=${ZIG:-zig}
SDK=${SDK:-$(xcrun --sdk iphoneos --show-sdk-path 2>/dev/null)}
LD=${LD:-ld64.lld}
OBJ=build/obj
APP=Payload/LiquidGlass.app

rm -rf "$OBJ"
mkdir -p "$OBJ" "$APP"

CFLAGS="-target aarch64-ios.14.0 -isysroot $SDK -I $SDK/usr/include -F $SDK/System/Library/Frameworks -I src -I src/Features/OVOAI -fobjc-arc -O2 -w -c"

find src/App src/Core src/DesignSystem src/Shared src/Features \( -name '*.m' -o -name '*.c' \) | sort > build/files.txt
echo "源文件 $(wc -l < build/files.txt) 个"

compile_one() {
  f="$1"
  o="$OBJ/$(echo "$f" | sed 's#src/##; s#/#_#g; s#\.m$#.o#; s#\.c$#.o#')"
  if [[ "$f" == *.c ]]; then
    CF="-target aarch64-ios.14.0 -isysroot $SDK -I $SDK/usr/include -I src -I src/Features/OVOAI -O2 -w -c"
  else
    CF="$CFLAGS"
  fi
  $ZIG cc $CF "$f" -o "$o" 2> "$o.log" || { echo "FAIL $f"; cat "$o.log"; exit 1; }
}
export -f compile_one
export ZIG SDK OBJ CFLAGS
cat build/files.txt | xargs -P 8 -I{} bash -c 'compile_one "$@"' _ {}

echo "编译完成，链接…"
FRAMEWORKS="-framework UIKit -framework Foundation -framework CoreGraphics -framework QuartzCore \
-framework AVFoundation -framework AudioToolbox -framework Photos -framework PhotosUI \
-framework CoreImage -framework Security -framework CoreText -framework ImageIO -framework CoreMedia \
-framework MobileCoreServices -framework UniformTypeIdentifiers -framework WebKit \
-framework LocalAuthentication -framework Speech -framework UserNotifications \
-framework SystemConfiguration -framework JavaScriptCore -framework CoreVideo \
-framework Vision -framework CoreBluetooth -framework CoreLocation -lxml2 -lz"

$LD -arch arm64 -platform_version ios 14.0 14.0 -o "$APP/LiquidGlass" $OBJ/*.o \
  -F "$SDK/System/Library/Frameworks" $FRAMEWORKS \
  -lSystem -lobjc -L "$SDK/usr/lib"

# 版本号写进清单（根目录与 Payload 两份）
for f in Info.plist "$APP/Info.plist"; do
  [ -f "$f" ] || continue
  sed -i "/CFBundleShortVersionString/{n;s|<string>.*</string>|<string>$VER</string>|}" "$f"
  sed -i "/CFBundleVersion/{n;s|<string>.*</string>|<string>$VCODE</string>|}" "$f"
done
cp Info.plist "$APP/Info.plist"
cp Assets/*.png "$APP/" 2>/dev/null || true
mkdir -p "$APP/Kawaii"
cp Assets/Kawaii/*.png "$APP/Kawaii/" 2>/dev/null || true

echo "链接完成：$(ls -lh "$APP/LiquidGlass" | awk '{print $5}')"
rm -f "ovo-chatslo-${VER}.ipa"
zip -qry "ovo-chatslo-${VER}.ipa" Payload
echo "打包完成：ovo-chatslo-${VER}.ipa $(ls -lh "ovo-chatslo-${VER}.ipa" | awk '{print $5}')"
